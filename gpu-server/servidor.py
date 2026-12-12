#!/usr/bin/env python3
"""Servicio de transcripción para voz-claude (el portátil) a través de Tailscale.

  POST /transcribir   cuerpo = WAV; cabecera opcional X-Pista (vocabulario) → {"texto", "segundos", "modelo"}
  GET  /estado        → si el modelo está cargado en la GPU

Solo escucha en la IP que le pongas en WHISPER_HOST (la de Tailscale de este PC). Carga el modelo en la GPU al primer uso y lo
descarga tras INACTIVO segundos sin peticiones, para devolver la memoria a otros programas que usen la GPU.
"""
import gc
import json
import os
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import unquote

# Las librerías de CUDA (cuBLAS, cuDNN) vienen en paquetes de pip: hay que exponerlas antes de cargar ctranslate2
if "WHISPER_LIBS" not in os.environ:
    import nvidia.cublas.lib
    import nvidia.cudnn.lib
    libs = [list(nvidia.cublas.lib.__path__)[0], list(nvidia.cudnn.lib.__path__)[0]]
    os.environ["LD_LIBRARY_PATH"] = ":".join(libs + [os.environ.get("LD_LIBRARY_PATH", "")])
    os.environ["WHISPER_LIBS"] = "1"
    os.execv(sys.executable, [sys.executable] + sys.argv)

import io  # noqa: E402
import wave  # noqa: E402

import numpy as np  # noqa: E402
from faster_whisper import WhisperModel  # noqa: E402

MODELO = os.environ.get("WHISPER_MODELO", "large-v3")
HOST = os.environ.get("WHISPER_HOST", "127.0.0.1")   # pon aquí la IP de Tailscale de este PC (tailscale ip -4)
PUERTO = int(os.environ.get("WHISPER_PUERTO", "9876"))
INACTIVO = int(os.environ.get("WHISPER_INACTIVO", str(15 * 60)))
MAX_BYTES = 10 * 1024 * 1024

cerrojo = threading.Lock()
modelo = None
ultimo_uso = 0.0


def cargar():
    global modelo
    if modelo is None:
        t = time.time()
        modelo = WhisperModel(MODELO, device="cuda", compute_type="float16")
        print(f"modelo {MODELO} cargado en {time.time() - t:.1f} s", flush=True)


def vigilante():
    global modelo
    while True:
        time.sleep(30)
        with cerrojo:
            if modelo is not None and time.time() - ultimo_uso > INACTIVO:
                modelo = None
                gc.collect()
                print("modelo descargado por inactividad", flush=True)


class Peticion(BaseHTTPRequestHandler):
    def responder(self, codigo, datos):
        cuerpo = json.dumps(datos, ensure_ascii=False).encode()
        self.send_response(codigo)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(cuerpo)))
        self.end_headers()
        self.wfile.write(cuerpo)

    def do_GET(self):
        global ultimo_uso
        if self.path == "/estado":
            self.responder(200, {"modelo": MODELO, "cargado": modelo is not None})
        elif self.path == "/calentar":
            # El portátil lo pide al empezar a escuchar: el modelo se carga mientras hablas
            def calentar():
                global ultimo_uso
                with cerrojo:
                    cargar()
                    ultimo_uso = time.time()
            threading.Thread(target=calentar, daemon=True).start()
            self.responder(200, {"modelo": MODELO, "cargado": modelo is not None})
        else:
            self.responder(404, {"error": "no existe"})

    def do_POST(self):
        global ultimo_uso
        if self.path != "/transcribir":
            return self.responder(404, {"error": "no existe"})
        largo = int(self.headers.get("Content-Length", 0))
        if not 0 < largo <= MAX_BYTES:
            return self.responder(413, {"error": "audio vacío o demasiado largo"})
        datos = self.rfile.read(largo)
        pista = unquote(self.headers.get("X-Pista", "")) or None
        # El WAV se lee aquí (16 kHz, mono, 16 bits, como lo graba el portátil): así no depende de PyAV
        try:
            with wave.open(io.BytesIO(datos)) as w:
                if (w.getframerate(), w.getnchannels(), w.getsampwidth()) != (16000, 1, 2):
                    return self.responder(415, {"error": "el WAV tiene que ser de 16 kHz, mono y 16 bits"})
                audio = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
        except wave.Error as e:
            return self.responder(400, {"error": f"WAV no válido: {e}"})
        with cerrojo:
            t_carga = time.time()
            cargar()
            t_carga = time.time() - t_carga
            t = time.time()
            segmentos, _ = modelo.transcribe(audio, language="es", beam_size=5, initial_prompt=pista,
                                             vad_filter=True, condition_on_previous_text=False)
            texto = " ".join(s.text.strip() for s in segmentos).strip()
            segundos = time.time() - t
            ultimo_uso = time.time()
        print(f"{segundos:.2f} s (+{t_carga:.1f} s de carga) → {texto}", flush=True)
        self.responder(200, {"texto": texto, "segundos": round(segundos, 2), "carga": round(t_carga, 1),
                             "modelo": MODELO})

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    threading.Thread(target=vigilante, daemon=True).start()
    print(f"escuchando en http://{HOST}:{PUERTO} con {MODELO}", flush=True)
    ThreadingHTTPServer((HOST, PUERTO), Peticion).serve_forever()

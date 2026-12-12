# Pasos: montarlo y ejecutarlo en local

Dos caminos, mismo resultado:

- **A. A mano**: [Parte 1](#parte-1-el-portátil) (portátil) y, si tienes otro PC con GPU NVIDIA, [Parte 2](#parte-2-whisper-en-un-pc-con-gpu-opcional-pero-recomendado).
- **B. Pedírselo a Claude Code**: [las peticiones, al final](#b-pídeselo-a-claude-code). Así se hizo el original.

Versión en inglés: [STEPS.md](../STEPS.md).

## Qué necesitas

- Un portátil Linux con **PipeWire**, **niri** y **Quickshell** (mira [claude-niri-desktop](https://github.com/JuanjoSegui/claude-niri-desktop); sirve cualquier `shell.qml` si su elemento raíz expone los colores del [paso 6](#6-la-burbuja-en-quickshell)).
- **Claude Code** instalado y con sesión iniciada (`claude` en el `PATH`).
- Python 3 y `curl`.
- Opcional: otro PC con **GPU NVIDIA** y [Tailscale](https://tailscale.com) en los dos equipos.

Los comandos con `sudo` los ejecutas tú: léelos antes.

---

## Parte 1: el portátil

### 1. Paquetes

```bash
sudo apt install pipewire-bin wireplumber curl python3-venv alacritty mpv playerctl brightnessctl upower
```

`pw-record` y `pw-play` vienen con `pipewire-bin`. `alacritty` es la terminal que se abre cuando algo necesita `sudo`; `mpv`, `playerctl`, `brightnessctl` y `upower` son lo que usa Claude para música, volumen, brillo y batería (están en las listas de permisos).

### 2. Piper: la voz

```bash
python3 -m venv ~/.local/share/piper/venv
~/.local/share/piper/venv/bin/pip install piper-tts
mkdir -p ~/.local/share/piper/voces && cd ~/.local/share/piper/voces
curl -LO https://huggingface.co/rhasspy/piper-voices/resolve/main/es/es_ES/davefx/medium/es_ES-davefx-medium.onnx
curl -LO https://huggingface.co/rhasspy/piper-voices/resolve/main/es/es_ES/davefx/medium/es_ES-davefx-medium.onnx.json
```

Comprueba que habla (el script usa estas rutas exactas: mira `PIPER` y `VOZ_PIPER` al principio de `voz-claude`):

```bash
echo "Hola, me oyes bien" | ~/.local/share/piper/venv/bin/piper -m ~/.local/share/piper/voces/es_ES-davefx-medium.onnx -f /tmp/hola.wav && pw-play /tmp/hola.wav
```

### 3. Opcional: whisper.cpp de respaldo

Solo se usa si el PC de la GPU no contesta (o si no tienes PC con GPU; entonces espera resultados peores, mira el README).

```bash
sudo apt install build-essential cmake git
git clone https://github.com/ggml-org/whisper.cpp ~/.local/src/whisper.cpp
cd ~/.local/src/whisper.cpp && cmake -B build && cmake --build build -j --config Release
sh ./models/download-ggml-model.sh small      # el script busca models/ggml-small.bin
```

El script llama a `~/.local/src/whisper.cpp/build/bin/whisper-cli`. Cambia `WHISPER` al principio de `voz-claude` si lo tienes en otro sitio.

### 4. Copiar los archivos

Desde la carpeta de este repositorio:

```bash
install -Dm755 laptop/voz-claude          ~/.local/bin/voz-claude
install -Dm755 laptop/voz-claude-terminal ~/.local/bin/voz-claude-terminal
install -Dm644 laptop/instrucciones/CLAUDE.md                 ~/.local/share/voz-claude/CLAUDE.md
install -Dm644 laptop/instrucciones/permisos.json             ~/.local/share/voz-claude/permisos.json
install -Dm644 laptop/instrucciones/permisos-confirmado.json  ~/.local/share/voz-claude/permisos-confirmado.json
install -Dm644 laptop/quickshell/Voz.qml                      ~/.config/quickshell/Voz.qml
```

Después, **edita `~/.local/share/voz-claude/CLAUDE.md`**: la sección «El equipo» describe mi ThinkPad. Pon ahí tu equipo (gestor de ventanas, navegador, gestor de archivos, los comandos que quieres que use). Es lo que Claude sabe de tu ordenador.

`voz-claude` espera `qs` (el comando corto de Quickshell) en `~/.local/bin/qs`. Si tu binario está en otro sitio, cambia `QS` al principio del script.

### 5. La tecla en niri

Añade a `~/.config/niri/config.kdl`, dentro de `binds { … }`:

```kdl
Mod+A hotkey-overlay-title="Hablar con Claude (otra vez para terminar)" { spawn-sh "$HOME/.local/bin/voz-claude"; }
```

y fuera de él, una regla para que la terminal de `sudo` flote:

```kdl
window-rule {
    match app-id="^voz-terminal$"
    open-floating true
    default-column-width { fixed 760; }
    default-window-height { fixed 340; }
}
```

niri recarga el archivo solo; `niri validate` lo comprueba.

### 6. La burbuja en Quickshell

En `~/.config/quickshell/shell.qml`, junto a tus otros componentes (dentro del elemento raíz), añade:

```qml
Voz {
    id: voz
    theme: root
}
```

`Voz.qml` lee estos colores del elemento raíz: `accent`, `accentText`, `bad`, `dim`, `fg`, `good`, `warn` y la fuente de iconos `iconFont` (una fuente Material Icons). El escritorio de [claude-niri-desktop](https://github.com/JuanjoSegui/claude-niri-desktop) ya los tiene; con otro shell, defínelos en tu raíz o edita `Voz.qml`.

Quickshell recarga al guardar. Prueba la burbuja:

```bash
~/.local/bin/qs ipc call voz estado respuesta "-" "Funciona"
```

### 7. Probar sin micrófono

```bash
voz-claude decir "Hola, esto es una prueba"      # solo la voz
voz-claude texto "¿Qué hora es?"                  # toda la cadena, escrita en vez de hablada
```

La segunda hace copia de `shell.qml` y `config.kdl`, llama a Claude Code con los permisos limitados y contesta en la burbuja y en voz alta. Registro de cada paso y su tiempo: `~/.local/share/voz-claude/registro.log`.

### 8. Pruébalo

**Super+A**, habla, **Super+A**. **Esc** mientras escucha, cancela. Di **«deshaz»** para restaurar la copia que se hizo antes de la última orden.

Para lo que necesita `sudo` (por ejemplo «instala VLC»), Claude nunca ejecuta `sudo`: contesta con el comando exacto y se abre una terminal flotante que lo enseña, pregunta y te deja escribir **tu** contraseña allí.

---

## Parte 2: Whisper en un PC con GPU (opcional, pero recomendado)

En la máquina con la GPU. Los dos PC necesitan Tailscale (`tailscale ip -4` da la dirección de cada uno).

### 1. Entorno de Python

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh        # si no tienes uv
mkdir -p ~/whisper-voz && cd ~/whisper-voz
uv venv --python 3.12 venv
uv pip install --python venv/bin/python faster-whisper nvidia-cublas-cu12 nvidia-cudnn-cu12
```

Usé faster-whisper 1.2.1 con ctranslate2 4.9.2, y cuBLAS y cuDNN **de pip** (`servidor.py` los añade solo a `LD_LIBRARY_PATH`). La parte delicada es la pareja CUDA/cuDNN: si al cargar el modelo con la primera petición te da un error de cuDNN, mira qué cuDNN pide tu versión de ctranslate2 y fija esa.

### 2. El servicio

```bash
cp gpu-server/servidor.py ~/whisper-voz/
mkdir -p ~/.config/systemd/user && cp gpu-server/whisper-voz.service ~/.config/systemd/user/
$EDITOR ~/.config/systemd/user/whisper-voz.service      # pon la IP de Tailscale de ESTE PC en WHISPER_HOST
systemctl --user daemon-reload && systemctl --user enable --now whisper-voz
journalctl --user -u whisper-voz -f
```

Escucha **solo en esa dirección de Tailscale**, así que nada de fuera de tu red puede llegar a él. El modelo (large-v3, unos 3 GB de descarga) se carga al primer uso y se descarga a los 15 minutos sin peticiones (`WHISPER_INACTIVO`), devolviendo la memoria de la GPU a otros programas. Para que siga funcionando sin sesión iniciada: `loginctl enable-linger $USER`.

### 3. Apuntar el portátil a él

En la tecla de niri del paso 5 de la Parte 1, pon la variable:

```kdl
Mod+A hotkey-overlay-title="Hablar con Claude (otra vez para terminar)" { spawn-sh "VOZ_SERVIDOR=http://100.x.y.z:9876 $HOME/.local/bin/voz-claude"; }
```

(`100.x.y.z` = la IP de Tailscale del PC con la GPU.) Comprueba desde el portátil:

```bash
curl http://100.x.y.z:9876/estado       # {"modelo": "large-v3", "cargado": false}
```

Al empezar a escuchar, el script también le pide al servidor que cargue el modelo mientras hablas, para que la primera orden no tarde. Si el servidor no contesta, el portátil usa whisper.cpp solo (la burbuja lo dice).

---

## Cómo funciona la seguridad

Tres capas, en el orden en que las encuentras:

1. **Ves lo que ha entendido** en la burbuja antes de que Claude actúe, y Esc cancela mientras escucha.
2. **Copia antes de cada orden** (`shell.qml` y `config.kdl`): decir «deshaz» la restaura.
3. **Permisos.** Claude Code corre con `--settings` apuntando a `permisos.json`: puede editar las configuraciones de Quickshell y niri y ejecutar una lista corta de comandos (`niri msg`, `wpctl`, `brightnessctl`, `playerctl`, `upower`, `curl -s`…). `sudo`, `rm`, `mv`, `systemctl`, `apt`, `kill` y apagar están **prohibidos**. Cuando una orden los necesita, Claude responde `CONFIRMAR: <lo que va a hacer>`; la burbuja lo pregunta en voz alta; solo si lo siguiente que dices es «sí» se ejecuta, una vez, con `permisos-confirmado.json`, que permite borrar y apagar pero **nunca `sudo`**.

`sudo` pasa por la terminal flotante: se enseña el comando, tú confirmas y escribes la contraseña; Claude no la ve nunca.

Lee los dos archivos de permisos y apriétalos: son cortos y están hechos para editarse.

## Otros idiomas

Este sistema ya está en español. Si quieres otro idioma, cambia: `-l es` en `voz-claude` y `language="es"` en `gpu-server/servidor.py` (Whisper), la voz de Piper (`VOZ_PIPER`), las palabras de `SI`/`NO` y `PISTA_WHISPER` en `voz-claude`, la expresión regular de «deshaz», los textos de `Voz.qml` y `laptop/instrucciones/CLAUDE.md` (le dice a Claude que conteste en español).

## Quitarlo

- Portátil: borra la tecla `Mod+A` y la regla `voz-terminal` de `config.kdl`, el bloque `Voz { … }` de `shell.qml`, y después `~/.config/quickshell/Voz.qml`, `~/.local/bin/voz-claude*` y `~/.local/share/voz-claude`.
- PC con GPU: `systemctl --user disable --now whisper-voz`, y borra `~/whisper-voz` y el archivo `.service`.

---

## B. Pídeselo a Claude Code

Abre Claude Code en el portátil (con el escritorio de claude-niri-desktop en marcha) y dale estas peticiones, una a una. Están basadas en las que se usaron para montar el original (aquellas no eran literalmente estas); Claude Code puede leer este repositorio como referencia.

1. > Quiero hablarle a mi escritorio. Pulso un atajo, hablo, y lo que diga lo haces tú. La voz se transcribe en local con Whisper, y tengo que ver en el widget que me estás escuchando y lo que has entendido. Antes de nada, mira qué procesador tiene este portátil y dime qué modelo de Whisper aguanta.
2. > Compila whisper.cpp y descarga los modelos base, small y medium. Grábame 5 segundos diciendo una orden y compáralos: lo que tarda cada uno y lo que entiende.
3. > Ahora únelo todo: al pulsar el atajo graba, al volver a pulsarlo transcribe, y el texto se lo pasas a Claude Code sin interfaz para que lo haga.
4. > Pon en el widget una burbuja: «escuchando…» mientras hablo, luego lo que has entendido y lo que vas a hacer. Y contéstame en voz alta con una voz española que funcione en local (Piper).
5. > Si lo que te pido borra algo, usa sudo o apaga el equipo, dímelo en voz alta y espera a que te diga «sí». Haz copia antes de cada orden para que pueda decir «deshaz».
6. > En el PC con la GPU, monta un servicio de Whisper (faster-whisper, large-v3) al que el portátil llegue solo por Tailscale, y compara su velocidad y sus aciertos con los del portátil.

Todo lo que construya es lo que hay en `laptop/` y `gpu-server/`. Compara su resultado con estos archivos: es más rápido que empezar de cero y aprendes qué hace cada pieza.

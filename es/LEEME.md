# Háblale a tu escritorio Linux: Whisper + Claude Code

Pulsa **Super+A**, di lo que quieres y pulsa **Super+A** otra vez. Whisper pasa tu voz a texto, Claude Code lo hace y una voz local (Piper) te contesta en voz alta. Una burbuja en el widget te enseña lo que ha entendido y lo que está haciendo.

Va sobre el escritorio con niri y Quickshell de [claude-niri-desktop](https://github.com/JuanjoSegui/claude-niri-desktop), y sale en un vídeo: <!-- enlace del vídeo -->

![La burbuja contestando](../screenshots/bubble-answer.png)

## Cómo funciona

```
Super+A ─► micrófono (pw-record)
              │
              ▼
   Whisper large-v3 en un PC con GPU por Tailscale   (de respaldo: whisper.cpp «small» en el portátil)
              │  texto
              ▼
   burbuja: «lo que he oído» ─► copia de tu configuración (deshacer) ─► Claude Code sin interfaz, con permisos limitados
              │
              ▼
   la respuesta en la burbuja y en voz alta (Piper, en local)
```

- **Tu voz no sale de tus máquinas.** El audio va del portátil a tu PC con GPU por Tailscale; a Claude solo llega el *texto*.
- **Claude no ve la pantalla.** Edita archivos (el widget, la configuración de niri) y ejecuta una lista corta de comandos permitidos.
- **Lo peligroso se pregunta antes.** Borrar, apagar o usar `sudo` no se hace: Claude responde `CONFIRMAR: …`, la burbuja lo pregunta en voz alta y no pasa nada salvo que lo siguiente que digas sea «sí».

![Pidiendo confirmación](../screenshots/bubble-confirm.png)

## Qué hay

| Carpeta | Qué es | Va en |
|---|---|---|
| `laptop/voz-claude` | El script: graba, transcribe, enseña la burbuja, hace copia, llama a Claude, confirma lo peligroso y contesta en voz alta | `~/.local/bin/` |
| `laptop/voz-claude-terminal` | La terminal flotante para lo que necesita `sudo`: enseña el comando, pregunta y la contraseña la escribes **tú** | `~/.local/bin/` |
| `laptop/quickshell/Voz.qml` | La burbuja (Esc cancela mientras escucha) | `~/.config/quickshell/` |
| `laptop/instrucciones/` | Lo que sabe Claude del equipo y sus permisos (normales y «tras un sí») | `~/.local/share/voz-claude/` |
| `gpu-server/` | Whisper large-v3 como un pequeño servicio HTTP, solo en tu IP de Tailscale; descarga el modelo a los 15 min sin uso | el PC con GPU |

## Ponerlo en marcha

**[PASOS.md](PASOS.md)** tiene todo el plan, de dos maneras: a mano (una hora, más o menos) o pidiéndoselo a Claude Code con las peticiones que lista.

Versión corta:

1. Portátil: `pipewire`, Piper con una voz española y, opcional, whisper.cpp de respaldo.
2. Copia los archivos de `laptop/` donde dice la tabla, añade la burbuja a tu `shell.qml` y la tecla a niri.
3. Opcional, pero vale la pena: el servicio con la GPU en otro PC (`gpu-server/`), por Tailscale.
4. `voz-claude texto "qué hora es"` para probar sin micrófono; después, **Super+A**.

## Con sinceridad

- Es una copia de lo que corre en un ThinkPad T480s con Debian 13, niri y Quickshell. No lo he probado en una instalación limpia de otro equipo: habrá que ajustar rutas.
- Whisper solo en ese portátil no bastó con mi voz y su micrófono (`small`: 1 orden de 4; `large-v3-turbo`: 3 de 4, pero 35 s cada una). Con `large-v3` en una GPU: 4 de 4 en 0,3 s. Ese es todo el motivo del servicio de la GPU.
- Claude Code corre sin interfaz con archivos de permisos (`--settings`). Léelos (`laptop/instrucciones/permisos*.json`) antes de fiarle tu equipo y cámbialos a tu gusto.

## Licencia

MIT. Mira [LICENSE](../LICENSE).

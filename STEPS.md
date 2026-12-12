# Steps: build it and run it locally

Two ways, same result:

- **A. Do it by hand**: [Part 1](#part-1-the-laptop) (laptop) and, if you have a spare PC with an NVIDIA GPU, [Part 2](#part-2-whisper-on-a-gpu-pc-optional-but-recommended).
- **B. Ask Claude Code to build it**: [prompts at the end](#b-ask-claude-code-to-build-it). It is how the original was made.

Spanish version: [es/PASOS.md](es/PASOS.md).

## What you need

- A Linux laptop with **PipeWire**, **niri** and **Quickshell** (see [claude-niri-desktop](https://github.com/JuanjoSegui/claude-niri-desktop); any `shell.qml` works if its root exposes the colours listed in [step 6](#6-the-bubble-in-quickshell)).
- **Claude Code** installed and logged in (`claude` in your `PATH`).
- Python 3 and `curl`.
- Optional: another PC with an **NVIDIA GPU** and [Tailscale](https://tailscale.com) on both machines.

Commands starting with `sudo` are yours to run; read them first.

---

## Part 1: the laptop

### 1. Packages

```bash
sudo apt install pipewire-bin wireplumber curl python3-venv alacritty mpv playerctl brightnessctl upower
```

`pw-record` and `pw-play` come with `pipewire-bin`. `alacritty` is the terminal used when something needs `sudo`; `mpv`, `playerctl`, `brightnessctl` and `upower` are what Claude uses for music, volume, brightness and battery (they are in the permission lists).

### 2. Piper: the voice

```bash
python3 -m venv ~/.local/share/piper/venv
~/.local/share/piper/venv/bin/pip install piper-tts
mkdir -p ~/.local/share/piper/voces && cd ~/.local/share/piper/voces
curl -LO https://huggingface.co/rhasspy/piper-voices/resolve/main/es/es_ES/davefx/medium/es_ES-davefx-medium.onnx
curl -LO https://huggingface.co/rhasspy/piper-voices/resolve/main/es/es_ES/davefx/medium/es_ES-davefx-medium.onnx.json
```

Check it speaks (the script uses these exact paths, see `PIPER` and `VOZ_PIPER` at the top of `voz-claude`):

```bash
echo "Hola, me oyes bien" | ~/.local/share/piper/venv/bin/piper -m ~/.local/share/piper/voces/es_ES-davefx-medium.onnx -f /tmp/hola.wav && pw-play /tmp/hola.wav
```

### 3. Optional: whisper.cpp as a fallback

Only used when the GPU PC does not answer (or if you have no GPU PC; then expect weaker results, see the README).

```bash
sudo apt install build-essential cmake git
git clone https://github.com/ggml-org/whisper.cpp ~/.local/src/whisper.cpp
cd ~/.local/src/whisper.cpp && cmake -B build && cmake --build build -j --config Release
sh ./models/download-ggml-model.sh small      # the script looks for models/ggml-small.bin
```

The script calls `~/.local/src/whisper.cpp/build/bin/whisper-cli`. Change `WHISPER` at the top of `voz-claude` if yours lives elsewhere.

### 4. Copy the files

From the folder of this repository:

```bash
install -Dm755 laptop/voz-claude          ~/.local/bin/voz-claude
install -Dm755 laptop/voz-claude-terminal ~/.local/bin/voz-claude-terminal
install -Dm644 laptop/instrucciones/CLAUDE.md                 ~/.local/share/voz-claude/CLAUDE.md
install -Dm644 laptop/instrucciones/permisos.json             ~/.local/share/voz-claude/permisos.json
install -Dm644 laptop/instrucciones/permisos-confirmado.json  ~/.local/share/voz-claude/permisos-confirmado.json
install -Dm644 laptop/quickshell/Voz.qml                      ~/.config/quickshell/Voz.qml
```

Then **edit `~/.local/share/voz-claude/CLAUDE.md`**: the section "El equipo" describes my ThinkPad. Put your machine there (window manager, browser, file manager, the commands you want it to use). It is what Claude knows about your computer.

`voz-claude` expects `qs` (Quickshell's short command) at `~/.local/bin/qs`. If your binary is somewhere else, change `QS` at the top of the script.

### 5. The key in niri

Add to `~/.config/niri/config.kdl`, inside `binds { … }`:

```kdl
Mod+A hotkey-overlay-title="Talk to Claude (press again to finish)" { spawn-sh "$HOME/.local/bin/voz-claude"; }
```

and outside it, a rule so the `sudo` terminal floats:

```kdl
window-rule {
    match app-id="^voz-terminal$"
    open-floating true
    default-column-width { fixed 760; }
    default-window-height { fixed 340; }
}
```

niri reloads the file by itself; `niri validate` checks it.

### 6. The bubble in Quickshell

In `~/.config/quickshell/shell.qml`, next to your other components (inside the root item), add:

```qml
Voz {
    id: voz
    theme: root
}
```

`Voz.qml` reads these colours from the root item: `accent`, `accentText`, `bad`, `dim`, `fg`, `good`, `warn` and the icon font `iconFont` (a Material icons font). The desktop in [claude-niri-desktop](https://github.com/JuanjoSegui/claude-niri-desktop) already has them; with another shell, define them on your root item or edit `Voz.qml`.

Quickshell reloads on save. Test the bubble:

```bash
~/.local/bin/qs ipc call voz estado respuesta "-" "It works"
```

### 7. Test without a microphone

```bash
voz-claude decir "Hola, esto es una prueba"      # only the voice
voz-claude texto "¿Qué hora es?"                  # the whole chain, typed instead of spoken
```

The second one makes a backup of `shell.qml` and `config.kdl`, calls Claude Code with the limited permissions and answers in the bubble and aloud. Log of every step and its time: `~/.local/share/voz-claude/registro.log`.

### 8. Try it

**Super+A**, speak, **Super+A**. **Esc** while it listens cancels. Say **"deshaz"** to restore the backup made before the last order.

For `sudo` things (for example "instala VLC") Claude never runs `sudo`: it answers with the exact command and a floating terminal opens, shows it, asks, and you type your own password there.

---

## Part 2: Whisper on a GPU PC (optional, but recommended)

On the machine with the GPU. Both PCs need Tailscale (`tailscale ip -4` gives each one's address).

### 1. Python environment

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh        # if you don't have uv
mkdir -p ~/whisper-voz && cd ~/whisper-voz
uv venv --python 3.12 venv
uv pip install --python venv/bin/python faster-whisper nvidia-cublas-cu12 nvidia-cudnn-cu12
```

I used faster-whisper 1.2.1 with ctranslate2 4.9.2, and cuBLAS and cuDNN **from pip** (`servidor.py` adds them to `LD_LIBRARY_PATH` itself). The CUDA/cuDNN pairing is the fiddly part: if you get a cuDNN error when the first request loads the model, check which cuDNN your ctranslate2 version wants and pin that one.

### 2. The service

```bash
cp gpu-server/servidor.py ~/whisper-voz/
mkdir -p ~/.config/systemd/user && cp gpu-server/whisper-voz.service ~/.config/systemd/user/
$EDITOR ~/.config/systemd/user/whisper-voz.service      # put THIS PC's Tailscale IP in WHISPER_HOST
systemctl --user daemon-reload && systemctl --user enable --now whisper-voz
journalctl --user -u whisper-voz -f
```

It listens **only on that Tailscale address**, so nothing outside your tailnet can reach it. The model (large-v3, ~3 GB download) loads on first use and unloads after 15 idle minutes (`WHISPER_INACTIVO`), giving the GPU memory back to other programs. To keep it running when you are not logged in: `loginctl enable-linger $USER`.

### 3. Point the laptop at it

In the niri bind from Part 1, step 5, set the variable:

```kdl
Mod+A hotkey-overlay-title="Talk to Claude (press again to finish)" { spawn-sh "VOZ_SERVIDOR=http://100.x.y.z:9876 $HOME/.local/bin/voz-claude"; }
```

(`100.x.y.z` = the GPU PC's Tailscale IP.) Check from the laptop:

```bash
curl http://100.x.y.z:9876/estado       # {"modelo": "large-v3", "cargado": false}
```

When you start listening, the script also asks the server to load the model while you speak, so the first command is not slow. If the server does not answer, the laptop falls back to whisper.cpp automatically (the bubble says so).

---

## How the safety works

Three layers, in the order you meet them:

1. **You see what it understood** in the bubble before Claude acts, and Esc cancels while listening.
2. **A backup before every order** (`shell.qml` and `config.kdl`): saying "deshaz" restores it.
3. **Permissions.** Claude Code runs with `--settings` pointing at `permisos.json`: it may edit the Quickshell and niri configs and run a short list of commands (`niri msg`, `wpctl`, `brightnessctl`, `playerctl`, `upower`, `curl -s`, …). `sudo`, `rm`, `mv`, `systemctl`, `apt`, `kill` and shutting down are **denied**. When an order needs them, Claude answers `CONFIRMAR: <what it will do>`; the bubble asks out loud; only if your next words are "sí" does it run once with `permisos-confirmado.json`, which allows deletion and shutdown but **never `sudo`**.

`sudo` goes through the floating terminal: the command is shown, you confirm, and you type the password; Claude never sees it.

Read both permission files and tighten them: they are short and meant to be edited.

## Other languages

Spanish is baked into: `-l es` in `voz-claude` and `language="es"` in `gpu-server/servidor.py` (Whisper), the Piper voice (`VOZ_PIPER`), the words in `SI`/`NO` and `PISTA_WHISPER` in `voz-claude`, the regular expression for "deshaz", the texts in `Voz.qml`, and `laptop/instrucciones/CLAUDE.md` (it tells Claude to answer in Spanish). Change those and you have another language.

## Take it off

- Laptop: delete the `Mod+A` bind and the `voz-terminal` rule from `config.kdl`, the `Voz { … }` block from `shell.qml`, then `~/.config/quickshell/Voz.qml`, `~/.local/bin/voz-claude*` and `~/.local/share/voz-claude`.
- GPU PC: `systemctl --user disable --now whisper-voz`, then delete `~/whisper-voz` and the `.service` file.

---

## B. Ask Claude Code to build it

Open Claude Code on the laptop (with the desktop from claude-niri-desktop running) and give it these, one at a time. They are modelled on the requests used to build the original (those were in Spanish and not word for word these); Claude Code can read this repository as its reference.

1. > I want to talk to my desktop. I press a key, speak, and you do what I said. The voice is transcribed locally with Whisper, and I need to see in the widget that you are listening and what you understood. First, check what processor this laptop has and tell me which Whisper model it can handle.
2. > Compile whisper.cpp and download the base, small and medium models. Record me saying a command for 5 seconds and compare them: how long each takes and what each understands.
3. > Join it all: pressing the key records, pressing it again transcribes, and you run the text with Claude Code without an interface.
4. > Put a bubble in the widget: "listening…" while I speak, then what you understood and what you are going to do. And answer me out loud with a Spanish voice that works locally (Piper).
5. > If what I ask deletes something, uses sudo or shuts the machine down, tell me out loud and wait until I say yes. Keep a backup before every order so I can say "undo".
6. > On my GPU PC, set up a Whisper service (faster-whisper, large-v3) that the laptop can reach over Tailscale only, and compare its speed and accuracy with the laptop's.

Everything it built is what is in `laptop/` and `gpu-server/`. Compare its output with these files; it is faster than starting from a blank page and you learn what each piece does.

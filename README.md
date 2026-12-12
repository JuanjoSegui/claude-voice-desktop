# Talk to your Linux desktop: Whisper + Claude Code

Press **Super+A**, say what you want, press **Super+A** again. Whisper turns your voice into text, Claude Code does it, and a local voice (Piper) answers out loud. A bubble in the widget shows what it heard and what it is doing.

Built on the niri + Quickshell desktop from [claude-niri-desktop](https://github.com/JuanjoSegui/claude-niri-desktop), and shown in a video: <!-- video link goes here -->

> **Language:** the system works in **Spanish** (Whisper is told `es`, the voice is Spanish, the "yes/no" words and the instructions to Claude are Spanish). The docs are in English and Spanish ([`es/`](es/LEEME.md)). See [Other languages](STEPS.md#other-languages) to change it.

![The bubble answering](screenshots/bubble-answer.png)

## How it works

```
Super+A ─► microphone (pw-record)
              │
              ▼
   Whisper large-v3 on a GPU PC over Tailscale   (fallback: whisper.cpp "small" on the laptop)
              │  text
              ▼
   bubble: "what I heard"  ─►  copy of your config (undo)  ─►  Claude Code, headless, limited permissions
              │
              ▼
   the answer in the bubble and out loud (Piper, local)
```

- **Your voice never leaves your machines.** The audio goes from the laptop to your own GPU PC over Tailscale; only the *text* goes to Claude.
- **Claude can't see the screen.** It edits files (the widget, the niri config) and runs a short list of allowed commands.
- **Dangerous things are asked first.** Deleting, shutting down or `sudo` are not done: Claude answers `CONFIRMAR: …`, the bubble asks out loud, and nothing happens unless the next thing you say is "yes".

![Asking for confirmation](screenshots/bubble-confirm.png)

## What is in here

| Folder | What | Goes in |
|---|---|---|
| `laptop/voz-claude` | The script: records, transcribes, shows the bubble, makes a backup, calls Claude, confirms dangerous things, answers aloud | `~/.local/bin/` |
| `laptop/voz-claude-terminal` | The floating terminal for anything that needs `sudo`: shows the command, asks, **you** type the password | `~/.local/bin/` |
| `laptop/quickshell/Voz.qml` | The bubble (Esc cancels while it listens) | `~/.config/quickshell/` |
| `laptop/instrucciones/` | What Claude knows about the machine, and its permissions (normal and "after a yes") | `~/.local/share/voz-claude/` |
| `gpu-server/` | Whisper large-v3 as a tiny HTTP service, only on your Tailscale IP, unloads the model after 15 idle minutes | the GPU PC |

## Get it running

**[STEPS.md](STEPS.md)** has the whole plan, in two ways: do it by hand (about an hour), or ask Claude Code to build it with the prompts it lists.

Short version:

1. Laptop: `pipewire`, Piper with a Spanish voice, optionally whisper.cpp as a fallback.
2. Copy the files from `laptop/` where the table says, add the bubble to your `shell.qml`, add the key to niri.
3. Optional but worth it: the GPU service on another PC (`gpu-server/`), reached over Tailscale.
4. `voz-claude texto "what time is it"` to test without a microphone; then **Super+A**.

## Honest notes

- This is a copy of what runs on one ThinkPad T480s with Debian 13, niri and Quickshell. I have not tested a fresh install on another machine: expect to adjust paths.
- Whisper on that laptop alone was not good enough with my voice and its microphone (`small`: 1 of 4 commands right; `large-v3-turbo`: 3 of 4 but 35 s each). With `large-v3` on a GPU: 4 of 4 in 0.3 s. That is the whole reason for the GPU service.
- Claude Code runs headless with `--settings` permission files. Read them (`laptop/instrucciones/permisos*.json`) before trusting them with your machine, and change them to taste.

## License

MIT. See [LICENSE](LICENSE).

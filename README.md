# aurora-omarchy

My configuration and notes for running Omarchy on an Apple Silicon Mac with
Aurora, after moving from macOS. Each fix is written up with its cause, the
solution, and how to check it.

## System

| | |
|---|---|
| Mac | MacBook Pro (14-inch, M1 Pro, 2021), `j314s` |
| OS | Arch Linux ARM with Aurora |
| Omarchy | 4.6.1 |
| Kernel | 7.3.0-1-100-ARCH |

Versions as of 2026-12-25.

## Fixes and changes

| Topic | What | Scope | Applied by |
|---|---|---|---|
| [Touchpad](docs/touchpad.md) | Scroll and swipe between workspaces in the same direction as macOS | Any Omarchy laptop | `install.sh` |
| [Touch ID](docs/touch-id.md) | Unlock the screen and use `sudo` with a fingerprint | Apple Silicon with Aurora (tested on `j314s`) | By hand |
| [Windows](docs/windows.md) | Thin line between tiled windows, no gaps, and scrolling columns that fill the screen | Any Omarchy | `install.sh` |
| [Audio](docs/audio.md) | Fix no sound from the built-in speakers | Apple Silicon (`j314s` / `AID8`) | By hand |
| [Sleep](docs/sleep.md) | Track ~0.6 W overnight sleep drain (`dp2hdmi-pwren` on `27.2`) | Apple Silicon (`j314s`, fw `27.2`) | Investigating |
| [Agents panel](docs/agents.md) | Show percentage left on subscription limit meters in the top bar | Any Omarchy | By hand |
| [Notifications](docs/notifications.md) | Clear visible or all notifications with a click (`omacom/omarchy#24463`) | Any Omarchy | By hand |
| [Power sounds](docs/power-sounds.md) | Play a sound when the charger is plugged in or unplugged | Any Omarchy laptop | By hand |
| [External monitor](docs/display.md) | Patched display driver for no signal over USB-C | Aurora kernels without PR #7592 | `display-driver.sh` (not yet tried) |
| [Local AI](docs/local-ai.md) | Qwen4 on the GPU: speed, pointer lag, and a Hyprland crash when GPU memory runs out | Apple Silicon (numbers for 32 GB) | Notes only |
| [Switchblade](docs/switchblade.md) | Second launcher on Alt+Shift+Space, with the Omarchy menu searchable in it | Any Omarchy; ARM needs a source build | `install.sh`, after building Switchblade |
| [Dictation (ASR)](docs/dictation.md) | Tried `tinyasr` and `omarchy-mlx` Whisper v3 Turbo for `en`+`vi`; staying on Superwhisper Cloud for now | Apple Silicon (`j314s`, 32 GB) | Notes only |
| [Gemini limits](docs/gemini.md) | Fix Gemini (Antigravity) sign-in and missing limits in the Agents panel | Omarchy 4.6.x with `agy` 1.6 | `patch-agy.sh` |

## Install

Files under `config/` mirror `~/.config`, and files under `bin/` go in
`~/.local/bin`. To link them into place:

```bash
./install.sh
```

The script is safe to re-run and backs up any file it replaces as
`<file>.bak.<timestamp>`. Keep this repo where it is, or run the script again
after moving it, because the links point here.

## Omarchy updates

`omarchy update` replaces `/usr/share/omarchy`, so nothing here edits that
folder. Our changes live in `~/.config`, which loads after Omarchy's defaults.
The exceptions are `patch-agy.sh`, which patches three Omarchy scripts in
`/usr/bin` and has to be run again after an update, and `display-driver.sh`,
which adds a patched display driver for the current kernel only.

After an update, check that everything is still in place:

```bash
git status              # shows whether an update edited a linked file
./install.sh            # restores any missing links
./patch-agy.sh          # re-applies the Gemini fix if it's still needed
hyprctl configerrors    # should print nothing
```

`omarchy refresh hyprland` and `omarchy reinstall` are different: they reset
configs to the defaults, and write through the links into this repo. To get our
version back, run `git restore config/` and then `./install.sh`.

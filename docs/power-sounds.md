# Power sounds: hear when the charger is plugged in or unplugged

- **Date:** 2026-12-30
- **Applies to:** Any Omarchy laptop (Omarchy shell service plugin; device-independent)
- **Tested on:** MacBook Pro 14-inch (M1 Pro, 2021, `j314s`), Omarchy 4.6.1 (loads; not yet tried with a real charger)

## Problem

Nothing plays when the power is plugged in or unplugged, and Omarchy has no
setting for it.

## Cause

The shell's battery service
(`/usr/share/omarchy/shell/plugins/services/battery/Service.qml`) already
notices the change and switches the power profile, but it doesn't run a hook.
Only low battery has one (`battery-low`).

## Fix

A small service plugin, [phucnguyen.power-sounds](../plugins/phucnguyen.power-sounds/Service.qml),
listens to the same UPower signal inside the shell that is already running, so
there is no extra background process. It plays `power-plug.oga` or
`power-unplug.oga` from `/usr/share/sounds/freedesktop/stereo/` (package
`sound-theme-freedesktop`) with `pw-play`.

Copy it into place and turn it on:

```bash
cp -rT plugins/phucnguyen.power-sounds ~/.config/omarchy/plugins/phucnguyen.power-sounds
omarchy-shell shell reloadPlugins
omarchy plugin enable phucnguyen.power-sounds
```

It ignores changes in the first 3 seconds after loading. UPower's state isn't
known right away, so starting on battery would otherwise play the unplug sound.

## Check

```bash
omarchy plugin validate ~/.config/omarchy/plugins/phucnguyen.power-sounds
omarchy plugin list --json | jq '.[] | select(.id == "phucnguyen.power-sounds").enabled'   # true
```

Then unplug the charger and plug it back in. Each should play its own sound.

## Undo

```bash
omarchy plugin remove phucnguyen.power-sounds
```

## Notes

- The dotfiles installer doesn't link this, because Omarchy rejects symlinks inside
  plugin folders. After editing the copy in this repo, run the `cp` line again,
  then `omarchy restart shell`: a plugin reload kept running the old code.
- **Why not clone `omarchy.battery`:** it also handles low battery warnings,
  power profiles and charge limits, and a clone would miss Omarchy's updates to
  them.
- **After an Omarchy update:** the plugin stays in place. If Omarchy adds its
  own plug sounds, remove it.

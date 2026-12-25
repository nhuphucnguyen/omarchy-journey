# Touchpad: scroll like macOS

**Date:** 2026-12-25

**Problem:** two-finger scrolling moved the opposite way to macOS.

**Fix:** turn on natural scrolling in `config/hypr/input.lua`:

```lua
hl.config({
  input = {
    touchpad = {
      natural_scroll = true,
    },
  },
})
```

This affects the touchpad only, not a mouse wheel. `./install.sh` links the
file into `~/.config/hypr` and reloads Hyprland.

**Check:**

```bash
hyprctl configerrors
hyprctl getoption input:touchpad:natural_scroll   # bool: true
```

**Undo:** set `natural_scroll = false`.

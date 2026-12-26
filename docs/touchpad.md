# Touchpad: scroll and swipe like macOS

## Scroll direction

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

## Three-finger workspace swipe

**Date:** 2026-12-26

**Problem:** after turning on natural scrolling, three-finger swipes between
workspaces still went the opposite way to macOS.

**Cause:** the swipes do not follow `natural_scroll`. Omarchy sets them
separately in `/usr/share/omarchy/default/hypr/gestures.lua`, with left going to
the previous workspace and right to the next.

**Fix:** unset both defaults and swap them in `config/hypr/input.lua`. Hyprland
rejects a second gesture on the same fingers and direction, so the unset has to
come first:

```lua
hl.gesture({ fingers = 3, direction = "left", action = "unset" })
hl.gesture({ fingers = 3, direction = "right", action = "unset" })
hl.gesture({ fingers = 3, direction = "left", action = function() hl.dispatch(hl.dsp.focus({ workspace = "r+1" })) end })
hl.gesture({ fingers = 3, direction = "right", action = function() hl.dispatch(hl.dsp.focus({ workspace = "r-1" })) end })
```

**Check:** `hyprctl configerrors` shows nothing, and swiping left goes to the
next workspace.

**Undo:** remove those four lines.

# Touchpad: scroll and swipe like macOS

- **Applies to:** Any Omarchy machine with a touchpad (Hyprland config; device-independent)
- **Tested on:** MacBook Pro 14-inch (M1 Pro, 2021, `j314s`), Omarchy 4.6.1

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

## Tap to click

**Date:** 2026-12-26

**Problem:** resting or brushing a finger on the touchpad clicked by accident.

**Fix:** add `tap_to_click = false` to the same `touchpad` block in
`config/hypr/input.lua`. Clicking now takes a physical press: one finger for
left click, two for right click, three for middle click.

**Check:**

```bash
hyprctl configerrors
hyprctl getoption input:touchpad:tap-to-click   # bool: false
```

**Undo:** remove `tap_to_click = false`.

## Workspace swipes

**Date:** 2026-12-26

**Problem:** after turning on natural scrolling, three- and four-finger swipes
between workspaces still went the opposite way to macOS.

**Cause:** the swipes do not follow `natural_scroll`. Omarchy sets them
separately in `/usr/share/omarchy/default/hypr/gestures.lua`, with left going to
the previous workspace and right to the next. Upstream says this is the intended
default ([omarchy#19170](https://github.com/omacom/omarchy/issues/19170)).

**Fix:** replace those gestures in `config/hypr/input.lua` with ones that read
the scroll setting on every swipe:

```lua
local function swipe_workspace(direction)
  local natural = hl.get_config("input.touchpad.natural_scroll") == true
  return ((direction == "left") == natural) and "r+1" or "r-1"
end

for _, direction in ipairs({ "left", "right" }) do
  hl.gesture({ fingers = 3, direction = direction, action = "unset" })
  hl.gesture({ fingers = 4, direction = direction, action = "unset" })
  hl.gesture({ fingers = 3, direction = direction, action = function() hl.dispatch(hl.dsp.focus({ workspace = swipe_workspace(direction) })) end })
  hl.gesture({ fingers = 4, direction = direction, action = function() hl.dispatch(hl.dsp.window.move({ workspace = swipe_workspace(direction) })) end })
end
```

| `natural_scroll` | Swipe left | Swipe right |
|---|---|---|
| `true` (like macOS) | Next workspace | Previous workspace |
| `false` (Omarchy's default) | Previous workspace | Next workspace |

Three fingers switch workspace. Four fingers take the active window along.

**Check:** `hyprctl configerrors` shows nothing, and swiping left goes to the
next workspace.

**Undo:** remove that block.

**After an Omarchy update:** if the default gestures change, Hyprland may report
`Can't remove a non-existent gesture` or `Gesture will be overshadowed by a
previous gesture`. Compare the block with Omarchy's `gestures.lua` and adjust
the unset lines.

# Windows: thin separators, no wasted space

- **Applies to:** Any Omarchy machine (Hyprland config; device-independent)
- **Tested on:** MacBook Pro 14-inch (M1 Pro, 2021, `j314s`), Omarchy 4.6.1

## Gaps and borders

**Date:** 2026-12-30

**Problem:** tiled windows ran into each other with nothing marking where one
ended and the next began.

**Cause:** Omarchy's "no gaps" toggle was on. It sets the gaps and also the
border to 0.

**Fix:** turn the toggle off:

```bash
omarchy hyprland window gaps toggle
```

That brings back Omarchy's defaults, which took more space than we wanted, so
`~/.config/hypr/looknfeel.lua` drops the gaps and keeps a thin border:

```lua
hl.config({
  general = {
    gaps_in = 0,
    gaps_out = 0,
    border_size = 1,
  },
})
```

| Setting | Omarchy's default | Ours |
|---|---|---|
| `gaps_in` (each side of a window, so doubled between two) | 5 | 0 |
| `gaps_out` (screen edges) | 10 | 0 |
| `border_size` | 2 | 1 |

Two windows side by side are now separated by a 2px line, 1px from each.

**Check:**

```bash
hyprctl configerrors
hyprctl getoption general:gaps_in       # 0 0 0 0
hyprctl getoption general:gaps_out      # 0 0 0 0
hyprctl getoption general:border_size   # int: 1
```

If the border is 0, the toggle is on again. This file should not exist:
`~/.local/state/omarchy/toggles/hypr/window-no-gaps.lua`.

**Undo:** remove that block.

## Empty strips beside scrolling columns

**Date:** 2026-12-30

**Problem:** with two windows side by side in the scrolling layout, about 15px
stayed empty on the left and right, on top of the gaps.

**Cause:** Omarchy sets `column_width = 0.49`, so two columns cover only 98% of
the screen.

**Fix:** make each column exactly half, in `~/.config/hypr/looknfeel.lua`:

```lua
hl.config({
  scrolling = {
    column_width = 0.5,
  },
})
```

Columns that are already open keep their old width. Reopen the windows, or
rebuild the workspace's layout (here workspace 1):

```bash
hyprctl eval 'o.workspace_mode({ workspace = "1", mode = "dwindle" })'
hyprctl eval 'o.workspace_mode({ workspace = "1", mode = "scrolling" })'
```

**Check:** `hyprctl getoption scrolling:column_width` shows `0.500000`, and two
columns reach both screen edges.

**Undo:** remove that block.

# Agents panel: show percentage left on limit meters

- **Date:** 2026-12-26
- **Applies to:** Any Omarchy machine (Omarchy shell widget; device-independent)
- **Tested on:** MacBook Pro 14-inch (M1 Pro, 2021, `j314s`), Omarchy 4.6.1

## Problem

The top bar's Agents panel (`omarchy.agents`) only shows a progress bar and
reset countdown for each subscription limit window. The exact percentage only
appears on hover.

## Fix

Clone the built-in plugin, remove the unused copied files, apply the patch, and
restart the shell:

```bash
omarchy plugin clone omarchy.agents
rm ~/.config/omarchy/plugins/$USER.agents/collectors.py ~/.config/omarchy/plugins/$USER.agents/README.md
patch -p1 -d ~/.config/omarchy/plugins/$USER.agents < patches/omarchy-agents-percent-left.patch
omarchy restart shell
```

Restarting the shell clears Qt's cached QML compile failure from the initial
clone, whose relative imports (`../panels/elsewhen/Model.js` and
`../panels/tailscale`) do not resolve outside `/usr/share/omarchy/shell/plugins/`.

What [omarchy-agents-percent-left.patch](../patches/omarchy-agents-percent-left.patch)
changes in `Panel.qml`:

- Rewrites those two `../panels/` imports to
  `file:///usr/share/omarchy/shell/plugins/panels/...`.
- Adds a `compactPercent` column in `CompactLimit` between the meter and the
  reset countdown, sized to `"100%"` so all meters stay aligned, formatted with
  `Commons.I18n.formatNumber` (clamped to `0–100%`), and tinted `urgent` when
  usage reaches 90% or more (`dim` otherwise).

## Check

```bash
omarchy plugin validate ~/.config/omarchy/plugins/$USER.agents
omarchy-plugin-list --json | jq '.[] | select(.id | test("agents"))'
```

The second command should show `$USER.agents` enabled and `omarchy.agents`
disabled. Open the Agents panel from the top bar and confirm each limit row
shows `%` left between the meter and reset time.

## Undo

```bash
omarchy plugin remove "$USER.agents"
omarchy restart shell
```

Removing the clone disables it, backs it up, and restores `omarchy.agents`.

## Notes

- The dotfiles installer does not link this because `omarchy-plugin-validate` rejects
  symlinks inside plugin directories, and `~/.config/omarchy/shell.json` holds
  live shell state.
- **After an Omarchy update:** the clone overrides
  `/usr/share/omarchy/shell/plugins/agents/`. To pick up upstream panel updates,
  remove the clone, re-run `omarchy plugin clone omarchy.agents`, drop the
  unused files, re-apply `patches/omarchy-agents-percent-left.patch`, and run
  `omarchy restart shell`.

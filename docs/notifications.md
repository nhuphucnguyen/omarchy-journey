# Notifications: clear visible or all notifications with a click

- **Date:** 2026-12-26
- **Applies to:** Any Omarchy machine (Omarchy shell service plugin; device-independent)
- **Tested on:** MacBook Pro 14-inch (M1 Pro, 2021, `j314s`), Omarchy 4.6.1

## Problem

With the mouse, a pile of notifications can only be cleared one `✕` at a time.
This backports the clear-buttons enhancement from
[omacom/omarchy#24463](https://github.com/omacom/omarchy/pull/24463) (commits
`628802f` and `1900e3f`): from the third card, **Clear all** sits above the
deck, and when some cards are tucked into a stack or past the bottom of the
screen, **Clear visible** takes the corner slot with **Clear all** beside it.

## Fix

Clone the built-in `omarchy.notifications` service plugin, apply the patch,
and restart the shell:

```bash
omarchy plugin clone omarchy.notifications
patch -p1 -d ~/.config/omarchy/plugins/$USER.notifications < patches/omarchy-notifications-clear-buttons.patch
omarchy restart shell
```

What [omarchy-notifications-clear-buttons.patch](../patches/omarchy-notifications-clear-buttons.patch)
changes in the cloned plugin:

- Adds `ClearButton.qml` above the deck and extends `mask: Region` so the
  buttons receive clicks while shifting the deck down by `clearAllRoom`.
- Adds `Layout.readable()` in `Layout.js` to collect only cards that can be
  read whole (front of each closed deck and cards of the open one that fit
  above the bottom edge).
- Updates `Service.qml` to show the buttons from the third card, debounce
  repeated clicks (`clearPause`), keep held cards back while hovering a clear
  button, and pass English fallbacks to `I18n.t(...)`:
  - `I18n.t("notifications.clearVisible", "Clear visible (%1)")`
  - `I18n.t("notifications.clearAll", "Clear all (%1)")`
  That avoids editing `/usr/share/omarchy/default/i18n/en/shell.json` on
  4.6.1 and picks up translations automatically once Omarchy ships those keys.

## Check

```bash
omarchy plugin validate ~/.config/omarchy/plugins/$USER.notifications
omarchy-plugin-list --json | jq '.[] | select(.id | test("notifications"))'
omarchy-shell notifications ping
```

The second command should show `$USER.notifications` enabled and
`omarchy.notifications` disabled, and the third should print `ok`.

Send 3+ notifications (for example across distinct apps with `notify-send -a`)
to confirm **Clear all** / **Clear visible** appear above the deck and clear
cards as expected.

## Undo

```bash
omarchy plugin remove "$USER.notifications"
omarchy restart shell
```

Removing the clone disables it, backs it up, and restores
`omarchy.notifications`.

## Notes

- The dotfiles installer does not link this because `omarchy-plugin-validate` rejects
  symlinks inside plugin directories, and `~/.config/omarchy/shell.json` holds
  live shell state.
- **After an Omarchy update:** the clone overrides
  `/usr/share/omarchy/shell/plugins/notifications/`. Once Omarchy includes PR
  #24463, remove the clone and restart the shell. To stay on an updated base
  before then, remove the clone, re-run `omarchy plugin clone omarchy.notifications`,
  re-apply `patches/omarchy-notifications-clear-buttons.patch`, and run
  `omarchy restart shell`.

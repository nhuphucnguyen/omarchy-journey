# Agents panel: fix Gemini (Antigravity) sign-in and limits

- **Date:** 2026-12-26
- **Applies to:** Omarchy 4.6.1 to 4.6.3 with `agy` 1.6.x (device-independent)
- **Tested on:** Omarchy 4.6.1 (Aurora), `agy` 1.6.4

## Problem

The Agents panel shows no Gemini limits ("Waiting for auth"), and Add agent >
Gemini fails at once with "sign-in didn't finish", although `agy` is signed in.

## Cause

`agy` 1.6 keeps its sign-in in the keyring as `antigravity-unified`. Omarchy
only looks for `antigravity`, and signs in with `agy acp --login`, which refuses
while a unified session is active.

## Fix

```bash
./patch-agy.sh
```

It applies [omarchy-agy-unified-sign-in.patch](../patches/omarchy-agy-unified-sign-in.patch)
to `omarchy-agent-usage-agy`, `omarchy-agent-account-add` and
`omarchy-agent-account-remove` in `/usr/bin`, after saving the originals under
`~/.local/state/aurora-omarchy/`. The patch is the script changes from
[omacom/omarchy#24653](https://github.com/omacom/omarchy/pull/24653) (commit
`6cb24b2`), a backport of the fix on `quattro`.

## Check

The script ends by printing the limits: `usageStatusText` should be empty and
`limits` should list the 5-hour and weekly windows.

## After an Omarchy update

The update replaces the patched scripts. Run `./patch-agy.sh` again: it does
nothing if the new version has the fix, and changes nothing if the patch no
longer fits.

## Undo

```bash
sudo patch -R -p2 -d /usr/bin < patches/omarchy-agy-unified-sign-in.patch
```

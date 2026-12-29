# Switchblade: a second launcher with the Omarchy menu in it

- **Applies to:** Any Omarchy machine. The build steps are for ARM Linux; x64 has [ready-made downloads](https://github.com/anomalyco/switchblade)
- **Tested on:** MacBook Pro 14-inch (M1 Pro, 2021, `j314s`), Omarchy 4.6.1

**Date:** 2026-12-29

[Switchblade](https://anoma.ly/switchblade/) opens with **Alt+Shift+Space**.
Super+Space still opens Omarchy's own menu.

## Build for ARM

**Problem:** Switchblade 0.1.4 has no ARM Linux download.

**Fix:** build it from source. This was tested with commit `681ac48`, Blood
0.0.26, wgpu-native v29.0.1.1 and Clang 23, with no source changes. Clang is
required; `gcc` alone is not enough.

```bash
sudo pacman -S --needed clang lld
git clone https://github.com/anomalyco/switchblade ~/Work/switchblade
cd ~/Work/switchblade
./scripts/install-toolchain.sh linux-arm64

curl -fL -o .toolchain/wgpu.zip https://github.com/gfx-rs/wgpu-native/releases/download/v29.0.1.1/wgpu-linux-aarch64-release.zip
echo "015fcdf1dbae82e614a783cc38017e5399ae0927a889fe9b69c9b664bc61b47a  .toolchain/wgpu.zip" | sha256sum -c -
unzip -q .toolchain/wgpu.zip -d .toolchain/wgpu

WGPU_NATIVE_PREFIX="$PWD/.toolchain/wgpu" ./scripts/build-linux.sh --release
```

The first build on this Mac used Clang unpacked into `.toolchain/llvm` instead
of installed with pacman. There, `. .toolchain/env.sh` sets the paths before
running `build-linux.sh`.

Then run `./install.sh` from this repo, and log in again or start it now:

```bash
uwsm-app -- ~/Work/switchblade/.build/switchblade --background
```

## Omarchy menu in Switchblade

**Problem:** Switchblade doesn't know about Omarchy's menu.

**Fix:** `bin/switchblade-omarchy` reads Omarchy's menu, plus any additions in
`~/.config/omarchy/extensions/omarchy-menu.jsonc`, and writes it as a
Switchblade extension.

| File | Purpose |
|---|---|
| `bin/switchblade-omarchy` | Builds the extension and runs its entries |
| `config/hypr/bindings.lua` | Alt+Shift+Space |
| `config/hypr/autostart.lua` | Starts Switchblade and refreshes the list at login |
| `config/omarchy/hooks/post-update.d/switchblade-omarchy` | Refreshes the list after `omarchy update` |

The list also refreshes when the shortcut is used and after running an entry.
Entries that don't apply are left out, and current settings get a ✓.

These are generated, so they aren't kept here:

- `~/.config/switchblade/extensions/omarchy/switchblade.toml`
- `~/.cache/switchblade-omarchy/`

**Limits:** submenus (`…`) open in Omarchy's own menu, because Switchblade
extensions can't be nested. Names are in English only.

**Check:**

```bash
hyprctl configerrors
switchblade-omarchy sync    # prints the number of actions and menus
~/Work/switchblade/.build/switchblade ext validate ~/.config/switchblade/extensions/omarchy
```

**After an Omarchy update:** the script copies the list of dynamic menus (fonts,
languages, kernels and so on) from `shell/plugins/menu/Menu.qml`. If one goes
missing, compare `PROVIDERS` in the script with that file.

**Undo:** remove the Switchblade lines from `bindings.lua` and `autostart.lua`,
delete the hook and script with their links, then:

```bash
~/Work/switchblade/.build/switchblade --quit
rm -r ~/.config/switchblade/extensions/omarchy ~/.cache/switchblade-omarchy
```

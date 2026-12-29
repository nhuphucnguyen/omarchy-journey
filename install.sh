#!/usr/bin/env bash
# Link every file under config/ to the same path under ~/.config, and every
# file under bin/ into ~/.local/bin.
# Safe to re-run. Existing files are backed up before being replaced.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
stamp="$(date +%Y%m%d%H%M%S)"

link_tree() {
  local src_root="$1" target_root="$2" src rel dest
  while IFS= read -r -d '' src; do
    rel="${src#"$src_root/"}"
    dest="$target_root/$rel"

    if [[ "$(readlink -f -- "$dest" || true)" == "$src" ]]; then
      echo "ok      $rel"
      continue
    fi

    mkdir -p -- "$(dirname -- "$dest")"
    if [[ -e "$dest" || -L "$dest" ]]; then
      mv -- "$dest" "$dest.bak.$stamp"
      echo "backup  $rel -> $rel.bak.$stamp"
    fi
    ln -s -- "$src" "$dest"
    echo "linked  $rel"
  done < <(find "$src_root" -type f -print0 | sort -z)
}

link_tree "$repo/config" "${XDG_CONFIG_HOME:-$HOME/.config}"
link_tree "$repo/bin" "$HOME/.local/bin"

# Apply Hyprland changes when running inside a Hyprland session.
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] && command -v hyprctl >/dev/null; then
  hyprctl reload
  hyprctl configerrors
fi

#!/usr/bin/env bash
# Link every file under config/ to the same path under ~/.config.
# Safe to re-run. Existing files are backed up before being replaced.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
target_root="${XDG_CONFIG_HOME:-$HOME/.config}"
stamp="$(date +%Y%m%d%H%M%S)"

while IFS= read -r -d '' src; do
  rel="${src#"$repo/config/"}"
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
done < <(find "$repo/config" -type f -print0 | sort -z)

# Apply Hyprland changes when running inside a Hyprland session.
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] && command -v hyprctl >/dev/null; then
  hyprctl reload
  hyprctl configerrors
fi

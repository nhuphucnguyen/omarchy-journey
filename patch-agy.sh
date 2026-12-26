#!/usr/bin/env bash
# Teach Omarchy's Gemini scripts to find agy 1.6's sign-in. See docs/gemini.md.
# Safe to re-run; needed again after an Omarchy update that lacks the fix.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
patch_file="$repo/patches/omarchy-agy-unified-sign-in.patch"
bin="${1:-/usr/bin}"
backup="${XDG_STATE_HOME:-$HOME/.local/state}/aurora-omarchy/agy-backup-$(date +%Y%m%d%H%M%S)"
scripts=(omarchy-agent-usage-agy omarchy-agent-account-add omarchy-agent-account-remove)

if grep -q 'antigravity-unified' "$bin/omarchy-agent-usage-agy"; then
  echo "Already fixed: $bin/omarchy-agent-usage-agy knows the unified sign-in."
else
  # All or nothing: stop here if Omarchy's scripts have changed too much.
  patch --dry-run --batch --forward -p2 -d "$bin" <"$patch_file" >/dev/null || {
    echo "The patch no longer fits this Omarchy version. Nothing was changed." >&2
    exit 1
  }
  mkdir -p "$backup"
  for script in "${scripts[@]}"; do cp -p "$bin/$script" "$backup/"; done
  echo "Originals saved in $backup"

  as_root=()
  [[ -w $bin ]] || as_root=(sudo)
  "${as_root[@]}" patch --batch --forward --no-backup-if-mismatch -p2 -d "$bin" <"$patch_file"
fi

if [[ $bin == /usr/bin ]]; then
  omarchy-agent-usage-update --force agy
  jq '{usageStatusText, limits}' "${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/agents/usage/agy.json"
fi

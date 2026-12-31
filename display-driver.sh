#!/usr/bin/env bash
# Install or remove a patched Apple display driver (appledrm). See docs/display.md.
#   display-driver.sh install [appledrm.ko]
#   display-driver.sh undo
# "install" first keeps the current startup image in the boot menu as
# linux-aurora-stock, so a driver that gives no picture can be backed out.
set -euo pipefail

mode="${1:-}"
kernel="$(uname -r)"
module="${2:-$HOME/.cache/aurora-appledrm/appledrm.ko}"
dest="/usr/lib/modules/$kernel/updates/appledrm.ko"
uki=/boot/efi/EFI/Linux/omarchy_linux-aurora.efi
stock_name=linux-aurora-stock
stock=/boot/efi/EFI/Linux/omarchy_$stock_name.efi
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

die() { echo "display-driver: $*" >&2; exit 1; }

rebuild() { sudo depmod "$kernel" && sudo limine-mkinitcpio linux-aurora; }

# Print the checksum of the appledrm module inside the startup image.
image_driver() {
  rm -rf "$work/image"; mkdir "$work/image"
  sudo cat "$uki" >"$work/uki.efi"
  objcopy -O binary --only-section=.uname "$work/uki.efi" "$work/uname"
  [[ "$(tr -d '\0\n' <"$work/uname")" == "$kernel" ]] || return 1
  objcopy -O binary --only-section=.initrd "$work/uki.efi" "$work/initrd"
  (cd "$work/image" && lsinitcpio -x "$work/initrd" >/dev/null)
  local found
  found="$(find "$work/image" -name 'appledrm.ko*' -type f)"
  [[ -n $found && $(wc -l <<<"$found") == 1 ]] || return 1
  case $found in
  *.zst) zstd -dcq "$found" ;;
  *.xz) xz -dc "$found" ;;
  *.gz) gzip -dc "$found" ;;
  *) cat "$found" ;;
  esac | sha256sum | cut -d' ' -f1
}

sum() { sha256sum "$1" | cut -d' ' -f1; }

undo() {
  sudo rm -f "$dest"
  rebuild
  [[ "$(image_driver)" == "$(sum "/usr/lib/modules/$kernel/kernel/drivers/gpu/drm/apple/appledrm.ko")" ]] ||
    die "the startup image doesn't hold the original driver; start $stock_name from the boot menu"
  echo "Original driver restored. Restart to use it."
}

case "$mode" in
install)
  [[ -f $module ]] || die "no driver at $module"
  [[ "$(modinfo -F name "$module")" == appledrm ]] || die "$module is not appledrm"
  [[ "$(modinfo -F vermagic "$module")" == "$kernel "* ]] || die "$module was built for another kernel than $kernel"
  sudo test -f "$uki" || die "no startup image at $uki"

  # Never replace a kept image: by a second run, the current one is patched.
  if sudo test -f "$stock"; then
    echo "Boot menu already has $stock_name."
  else
    [[ ! -e $dest ]] || die "a patched driver is installed but $stock_name is missing; run undo first"
    size="$(sudo stat -c%s "$uki")"
    free="$(sudo df -B1 --output=avail /boot/efi | tail -n 1 | tr -dc 0-9)"
    # Room for the kept copy, and for the new image beside the old one.
    ((free > size * 2 + 4194304)) || die "not enough room on /boot/efi: $free bytes free, needs $((size * 2 + 4194304))"
    sudo cat "$uki" >"$work/stock.efi"
    sudo limine-entry-tool --add-uki "$stock_name" "$work/stock.efi" --comment "Original display driver: $kernel" --quiet
    sudo cmp -s "$work/stock.efi" "$stock" || die "could not keep the current startup image; nothing else was changed"
    echo "Kept the current startup image as $stock_name."
  fi

  sudo install -Dm644 "$module" "$dest"
  if rebuild && [[ "$(image_driver)" == "$(sum "$module")" ]]; then
    echo "Patched driver is in the startup image. Restart to use it."
  else
    echo "The startup image doesn't hold the patched driver. Undoing." >&2
    undo
    exit 1
  fi
  ;;
undo) undo ;;
*) die "usage: display-driver.sh install [appledrm.ko] | undo" ;;
esac

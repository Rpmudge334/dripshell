#!/usr/bin/env bash
# Optional host-side GRUB2 theme installer/uninstaller for Bazzite (DripShell).
# On Fedora Atomic / Bazzite (bootc/OSTree), /boot is mounted read-only at
# runtime and /boot/grub2/grub.cfg is managed by OSTree, which sources
# /boot/grub2/user.cfg for user customizations.
set -euo pipefail

CMD="${1:-install}"
SRC="/usr/share/red-dot-plasma/grub-theme"
DEST="/boot/grub2/themes/red-dot"
USER_CFG="/boot/grub2/user.cfg"
START_MARK="# >>> red-dot-plasma grub >>>"
END_MARK="# <<< red-dot-plasma grub <<<"

[ "$(id -u)" -eq 0 ] || { echo "Run with sudo (or via ujust red-dot-grub)." >&2; exit 1; }

REMOUNTED_RO=0
cleanup() {
  if [ "$REMOUNTED_RO" = 1 ]; then
    mount -o remount,ro /boot 2>/dev/null || true
  fi
}
trap cleanup EXIT

ensure_boot_rw() {
  local opts
  opts="$(findmnt -no OPTIONS /boot 2>/dev/null || true)"
  case ",$opts," in
    *,ro,*)
      mount -o remount,rw /boot
      REMOUNTED_RO=1
      ;;
  esac
}

strip_block() {
  [ -f "$USER_CFG" ] || return 0
  awk -v s="$START_MARK" -v e="$END_MARK" '
    $0 == s { skip=1; next }
    $0 == e { skip=0; next }
    !skip { print }
  ' "$USER_CFG" > "${USER_CFG}.tmp"
  mv "${USER_CFG}.tmp" "$USER_CFG"
}

case "$CMD" in
  install)
    [ -d "$SRC" ] || { echo "Missing pre-built GRUB theme at $SRC" >&2; exit 1; }
    BOOT_UUID="$(findmnt -no UUID /boot 2>/dev/null || true)"
    [ -n "$BOOT_UUID" ] || { echo "Could not determine UUID for /boot." >&2; exit 1; }

    ensure_boot_rw
    mkdir -p /boot/grub2/themes
    rm -rf "$DEST"
    cp -r "$SRC" "$DEST"
    chmod -R u=rwX,go=rX "$DEST"

    touch "$USER_CFG"
    strip_block
    cat >> "$USER_CFG" <<EOF
$START_MARK
insmod part_gpt
insmod ext2
insmod btrfs
insmod xfs
insmod gfxterm
insmod gfxmenu
insmod png
search --no-floppy --fs-uuid --set=reddot_boot $BOOT_UUID
set gfxmode=1920x1080,auto
terminal_output gfxterm
loadfont (\$reddot_boot)/grub2/themes/red-dot/grotesk-18.pf2
loadfont (\$reddot_boot)/grub2/themes/red-dot/grotesk-26.pf2
set theme=(\$reddot_boot)/grub2/themes/red-dot/theme.txt
export theme
$END_MARK
EOF
    sync
    echo "==> Red Dot GRUB2 theme installed via $USER_CFG (OSTree grub.cfg untouched)."
    echo "    Tap Esc or hold Shift at boot to see the DripShell boot menu."
    ;;

  uninstall)
    ensure_boot_rw
    rm -rf "$DEST"
    strip_block
    sync
    echo "==> Red Dot GRUB2 theme removed from $USER_CFG."
    ;;

  *)
    echo "Usage: $0 [install|uninstall]" >&2
    exit 1 ;;
esac

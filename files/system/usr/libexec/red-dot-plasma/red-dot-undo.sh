#!/usr/bin/env bash
# Restores user settings backed up before `ujust red-dot-apply`.
set -euo pipefail

STATE="$HOME/.local/state/red-dot-plasma"
BACKUP="$STATE/backup"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || true)"

[ "$(id -u)" -ne 0 ] || { echo "Run this as your normal user, not root." >&2; exit 1; }
[ -f "$BACKUP/complete" ] || { echo "No Red Dot Plasma backup found in $BACKUP." >&2; exit 1; }

REPLACED="$STATE/replaced-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$REPLACED"

echo "==> Restoring pre-Red-Dot settings from $BACKUP..."
while IFS= read -r p; do
  [ -n "$p" ] || continue
  if [ -e "$HOME/$p" ] || [ -L "$HOME/$p" ]; then
    mkdir -p "$REPLACED/$(dirname "$p")"
    mv -- "$HOME/$p" "$REPLACED/$p"
  fi
  if [ -e "$BACKUP/files/$p" ] || [ -L "$BACKUP/files/$p" ]; then
    mkdir -p "$HOME/$(dirname "$p")"
    cp -a -- "$BACKUP/files/$p" "$HOME/$p"
  fi
done < "$BACKUP/paths.txt"

# Remove generated monochrome icon theme
rm -rf "$HOME/.local/share/icons/RedDot-colloid-mono" "$HOME/.cache/icon-cache.kcache"

# Strip marked prompt block from ~/.bashrc
if [ -f "$HOME/.bashrc" ]; then
  awk '
    /^# >>> red dot prompt >>>$/ { skip=1; next }
    /^# <<< red dot prompt <<<$/ { skip=0; next }
    !skip { print }
  ' "$HOME/.bashrc" > "$HOME/.bashrc.reddot-tmp"
  mv "$HOME/.bashrc.reddot-tmp" "$HOME/.bashrc"
fi

systemctl --user daemon-reload 2>/dev/null || true
if [ -n "$QDBUS" ]; then
  dbus-send --session --type=signal /KIconLoader org.kde.KIconLoader.iconChanged int32:0 2>/dev/null || true
  "$QDBUS" org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
fi

echo "==> Restored! Your previous Red Dot configs were saved in $REPLACED."
echo "    Log out and back in (or restart plasmashell) to finish."

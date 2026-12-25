#!/usr/bin/env bash
# User-space applier for Red Dot Plasma on Bazzite (DripShell).
# All static assets (fonts, icons, cursor, plasmoids, wallpapers, color schemes)
# are baked into /usr/share by BlueBuild; this script backs up and configures
# the current user's Plasma session.
set -euo pipefail

export PYTHONDONTWRITEBYTECODE=1
SRC="/usr/share/red-dot-plasma"
TOOLS="$SRC/tools"
STATE="$HOME/.local/state/red-dot-plasma"

LAYOUT=1
ICONS=1
LAUNCHER=1
DRY=0
LIVE=1
YES=0

while [ $# -gt 0 ]; do
  case "$1" in
    --layout) LAYOUT=1 ;;
    --no-layout) LAYOUT=0 ;;
    --no-icons) ICONS=0 ;;
    --no-launcher) LAUNCHER=0 ;;
    --dry-run) DRY=1 ;;
    --files-only) LIVE=0 ;;
    --yes|-y) YES=1 ;;
    -h|--help)
      cat <<'HELP'
Usage: red-dot-apply.sh [options]
  --layout       set up the top bar, dock and desktop clock (default)
  --no-layout    keep your existing panels
  --no-icons     keep your current icon theme
  --no-launcher  do not bind the NonDot full-screen launcher in the layout
  --dry-run      show what would change and stop
  --files-only   write config files only without calling live Plasma DBus
  --yes          do not ask for confirmation
HELP
      exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
  shift
done

[ "$(id -u)" -ne 0 ] || { echo "Run this as your normal user, not root." >&2; exit 1; }
[ "$LIVE" = 1 ] || [ "$LAYOUT" = 0 ] || { echo "--layout requires a running Plasma session." >&2; exit 1; }

QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || true)"
if [ "$LIVE" = 1 ]; then
  [ -n "$QDBUS" ] || { echo "Missing qdbus-qt6 / qdbus6." >&2; exit 1; }
  "$QDBUS" org.kde.plasmashell /PlasmaShell >/dev/null 2>&1 \
    || { echo "Plasma is not running here. Run inside your KDE session or pass --files-only --no-layout." >&2; exit 1; }
fi

ADDED=(
  .config/reddot-prompt.bash
  .config/systemd/user/plasma-kwin_wayland.service.d/reddot-lockscreen.conf
)
CHANGED=(
  .config/kdeglobals
  .config/kdedefaults
  .config/kwinrc
  .config/plasmarc
  .config/plasmashellrc
  .config/kcminputrc
  .config/ksplashrc
  .config/kscreenlockerrc
  .config/konsolerc
  .config/plasma-org.kde.plasma.desktop-appletsrc
  .config/gtk-3.0
  .config/gtk-4.0
  .config/gtkrc
  .config/gtkrc-2.0
  .gtkrc-2.0
  .config/xsettingsd
  .config/Trolltech.conf
  .icons/default
  .config/fastfetch
)

if [ "$DRY" = 1 ]; then
  echo "Dry run (nothing will be changed):"
  echo "  Back up & update: ${CHANGED[*]}"
  echo "  Add user files:   ${ADDED[*]} + marked block in ~/.bashrc"
  [ "$LAYOUT" = 0 ] || echo "  Replace panels with Red Dot top bar, dock, and Gooey Clock"
  exit 0
fi

if [ "$YES" = 0 ] && [ -t 0 ]; then
  echo "Your current KDE settings will be backed up to $STATE/backup first."
  [ "$LAYOUT" = 0 ] || echo "Note: --layout replaces your current panels (ujust red-dot-undo restores them)."
  read -r -p "Apply Red Dot Plasma (DripShell) now? [y/N] " ans
  case "$ans" in [yY]|[yY][eE][sS]) ;; *) echo "Cancelled."; exit 0 ;; esac
fi

# 1. Backup existing settings (preserve the first pre-Red-Dot backup)
mkdir -p "$STATE"
if [ ! -f "$STATE/backup/complete" ]; then
  rm -rf "$STATE/backup"
  mkdir -p "$STATE/backup/files"
  : > "$STATE/backup/paths.txt"
  echo "==> Backing up settings to $STATE/backup"
else
  echo "==> Keeping original backup in $STATE/backup"
fi

for p in "${CHANGED[@]}" "${ADDED[@]}"; do
  grep -qxF -- "$p" "$STATE/backup/paths.txt" && continue
  if [ -e "$HOME/$p" ] || [ -L "$HOME/$p" ]; then
    mkdir -p "$STATE/backup/files/$(dirname "$p")"
    cp -a -- "$HOME/$p" "$STATE/backup/files/$p"
  fi
  printf '%s\n' "$p" >> "$STATE/backup/paths.txt"
done
: > "$STATE/backup/complete"

# 2. Install user-level drop-ins (prompt, fastfetch, lockscreen shell override)
echo "==> Installing user configs..."
mkdir -p "$HOME/.config/systemd/user/plasma-kwin_wayland.service.d"
cp "$SRC/desktop/shell/reddot-prompt.bash" "$HOME/.config/reddot-prompt.bash"

if [ -d /usr/share/plasma/shells/org.reddot.shell ]; then
  cp "$SRC/desktop/lockscreen/reddot-lockscreen.conf" \
     "$HOME/.config/systemd/user/plasma-kwin_wayland.service.d/reddot-lockscreen.conf"
fi

rm -rf "$HOME/.config/fastfetch"
cp -r "$SRC/desktop/fastfetch" "$HOME/.config/fastfetch"

B="$HOME/.bashrc"
touch "$B"
if ! grep -qF '# >>> red dot prompt >>>' "$B"; then
  printf '\n# >>> red dot prompt >>>\n[ -r ~/.config/reddot-prompt.bash ] && . ~/.config/reddot-prompt.bash\n# <<< red dot prompt <<<\n' >> "$B"
fi

[ "$ICONS" = 0 ] || rm -rf "$HOME/.local/share/icons/RedDot-colloid-mono"

# 3. Apply KDE Plasma theme, colors, fonts, cursor, Konsole, KWin swipe
set_() {
  local f="$1" k="$2" v="$3"; shift 3
  local g=()
  for x in "$@"; do g+=(--group "$x"); done
  kwriteconfig6 --file "$HOME/.config/$f" "${g[@]}" --key "$k" "$v"
}
get_() {
  local f="$1" k="$2" d="$3"; shift 3
  kreadconfig6 --file "$HOME/.config/$f" --group "$1" --key "$k" --default "$d"
}

if [ "$LIVE" = 1 ]; then
  plasma-apply-lookandfeel -a RedDot >/dev/null 2>&1 || echo "    Global theme will finish applying at next login."
  plasma-apply-colorscheme RedDotDark >/dev/null 2>&1 || true
  plasma-apply-wallpaperimage /usr/share/wallpapers/RedDotGrid >/dev/null 2>&1 || true
fi

python3 "$TOOLS/apply_colors.py" /usr/share/color-schemes/RedDotDark.colors "$HOME/.config/kdeglobals"

SG=",-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
for k in font menuFont toolBarFont; do
  set_ kdeglobals "$k" "Space Grotesk,11$SG" General
done
set_ kdeglobals smallestReadableFont "Space Grotesk,9$SG" General
set_ kdeglobals fixed "JetBrains Mono,12$SG" General
set_ kdeglobals activeFont "Space Grotesk,11,-1,5,500,0,0,0,0,0,0,0,0,0,0,1" WM
set_ kdeglobals LookAndFeelPackage RedDot KDE

if [ "$ICONS" = 1 ]; then
  set_ kdeglobals Theme RedDot-colloid Icons
else
  OLD="$(sed -n '/^\[Icons\]/,/^\[/s/^Theme=//p' "$STATE/backup/files/.config/kdeglobals" "$STATE/backup/files/.config/kdedefaults/kdeglobals" 2>/dev/null | head -1 || true)"
  set_ kdeglobals Theme "${OLD:-breeze-dark}" Icons
fi

set_ kcminputrc cursorTheme Bibata-Modern-Classic Mouse
set_ ksplashrc Theme RedDot KSplash
set_ ksplashrc Engine KSplashQML KSplash
set_ konsolerc DefaultProfile RedDot.profile "Desktop Entry"
set_ kscreenlockerrc Image "/usr/share/wallpapers/RedDotGrid/lock.png" Greeter Wallpaper org.kde.image General
set_ kscreenlockerrc PreviewImage "/usr/share/wallpapers/RedDotGrid/lock.png" Greeter Wallpaper org.kde.image General
set_ kwinrc reddot-swipeEnabled true Plugins
set_ kwinrc Rows "$(get_ kwinrc Number 1 Desktops)" Desktops

rm -f "$HOME/.cache/icon-cache.kcache"

if [ "$LIVE" = 1 ]; then
  dbus-send --session --type=signal /KIconLoader org.kde.KIconLoader.iconChanged int32:0 2>/dev/null || true
  "$QDBUS" org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
  systemctl --user daemon-reload 2>/dev/null || true

  if [ "$LAYOUT" = 1 ]; then
    MENU="org.kde.plasma.kickerdash"
    [ "$LAUNCHER" = 0 ] || MENU="io.github.noonios.nondotlauncher"
    R="$("$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "const LAUNCHER = \"$MENU\"; $(cat "$SRC/desktop/layout.js")" 2>&1)" || true
    case "$R" in
      *"layout applied"*) echo "==> Top bar, dock, and Gooey Clock applied." ;;
      *) echo "==> Note: layout script returned: $R" ;;
    esac
  fi
fi

echo "==> Done! Log out and back in so the lock screen clock and all apps pick up everything."
echo "    Undo anytime with: ujust red-dot-undo"

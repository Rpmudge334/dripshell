#!/usr/bin/env bash
# Build-time script for BlueBuild: installs all system-wide Red Dot Plasma
# ("DripShell") assets into /usr/share so they are baked immutably into Bazzite.
set -euo pipefail

export PYTHONDONTWRITEBYTECODE=1
WORD="${REDDOT_WORD:-DripShell}"
SRC="/usr/share/red-dot-plasma"
TOOLS="$SRC/tools"
SHARE="/usr/share"
SHELLSRC="/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen"

# Pinned upstream revisions & SHA-256 checksums from liuymi/red-dot-plasma
TELA="https://github.com/vinceliuice/Tela-circle-icon-theme"
TELA_REV="ee3cf47bcb05c3d99a0860b54254d2ff3d1d2c69"
COLLOID="https://github.com/vinceliuice/Colloid-icon-theme"
COLLOID_REV="ceac6608ecd0e40025cbc2ebbd32bf0e0f4ebc6a"
NONDOT="https://github.com/NooniOS/nondot-launcher"
NONDOT_REV="df1f04e04f29b4c95394a445963a268edeed72d5"
FONTS="https://raw.githubusercontent.com/google/fonts/00a38a53f92aef923b9353f40128e8f4552ddae4/ofl"
CURSOR="https://github.com/ful1e5/Bibata_Cursor/releases/download/v2.0.6/Bibata-Modern-Classic.tar.xz"

W="$(mktemp -d)"
trap 'rm -rf "$W"' EXIT

echo "==> [Red Dot Plasma] Downloading pinned upstream assets..."

download_file() {
  local name="$1" sha="$2" url="$3"
  curl -fsSL --retry 3 -o "$W/$name" "$url"
  echo "$sha  $W/$name" | sha256sum -c --status
}

clone_pinned() {
  local name="$1" url="$2" rev="$3"
  git init -q "$W/$name"
  git -C "$W/$name" fetch -q --depth 1 "$url" "$rev"
  git -C "$W/$name" -c advice.detachedHead=false checkout -q FETCH_HEAD
}

download_file SpaceGrotesk.ttf acad6de1fc93436f5c0f1f4137751ef04f1aea3063e7036535970ffcfbd79f72 "$FONTS/spacegrotesk/SpaceGrotesk%5Bwght%5D.ttf"
download_file JetBrainsMono.ttf 48715a42ec242c21e9f02692891e147d022299a52e48d5e413e1a942193ffeda "$FONTS/jetbrainsmono/JetBrainsMono%5Bwght%5D.ttf"
download_file Bibata.tar.xz 4cfe5256374d7a465e05d6590dbc10745dc9d362bf955eaa2ac79b4070b0f3aa "$CURSOR"
clone_pinned tela "$TELA" "$TELA_REV"
clone_pinned colloid "$COLLOID" "$COLLOID_REV"
clone_pinned nondot "$NONDOT" "$NONDOT_REV"

echo "==> [Red Dot Plasma] Generating desktop assets (word: $WORD)..."

mkdir -p \
  "$SHARE/color-schemes" \
  "$SHARE/konsole" \
  "$SHARE/wallpapers" \
  "$SHARE/plasma/look-and-feel" \
  "$SHARE/plasma/plasmoids" \
  "$SHARE/plasma/shells/org.reddot.shell/contents" \
  "$SHARE/kwin/effects" \
  "$SHARE/fonts/red-dot" \
  "$SHARE/icons/hicolor/scalable/apps" \
  "$SRC/login" \
  "$SRC/grub-theme"

# Fonts
install -m 644 "$W/SpaceGrotesk.ttf" "$SHARE/fonts/red-dot/SpaceGrotesk.ttf"
install -m 644 "$W/JetBrainsMono.ttf" "$SHARE/fonts/red-dot/JetBrainsMono.ttf"
command -v fc-cache >/dev/null && fc-cache -f "$SHARE/fonts/red-dot" || true

# Color schemes, Konsole, Wallpapers
python3 "$TOOLS/make_colors.py" "$SHARE/color-schemes" >/dev/null
python3 "$TOOLS/make_konsole.py" "$SHARE/konsole" >/dev/null
cp "$SRC/desktop/konsole/RedDot.profile" "$SHARE/konsole/"
python3 "$TOOLS/make_wallpaper.py" "$SHARE/wallpapers/RedDotGrid"
python3 "$TOOLS/make_lock.py" "$SHARE/wallpapers/RedDotGrid/lock.png"

# Look-and-feel splash screen with dot-matrix wordmark
rm -rf "$SHARE/plasma/look-and-feel/RedDot"
cp -r "$SRC/desktop/look-and-feel/RedDot" "$SHARE/plasma/look-and-feel/"
python3 "$TOOLS/dotword.py" "$WORD" 14 \
  "$SHARE/plasma/look-and-feel/RedDot/contents/splash/images/wordmark.png" \
  --max-width 760

# Gooey Clock plasmoid, KWin 3-finger swipe effect, launcher icon
rm -rf "$SHARE/plasma/plasmoids/org.reddot.gooeyclock" "$SHARE/kwin/effects/reddot-swipe"
cp -r "$SRC/desktop/plasmoids/org.reddot.gooeyclock" "$SHARE/plasma/plasmoids/"
cp -r "$SRC/desktop/kwin/reddot-swipe" "$SHARE/kwin/effects/"
install -m 644 "$SRC/desktop/launcher/reddot-launcher.svg" "$SHARE/icons/hicolor/scalable/apps/"

# Cursor theme
rm -rf "$SHARE/icons/Bibata-Modern-Classic"
tar -xf "$W/Bibata.tar.xz" -C "$SHARE/icons"

# Lock screen shell override (Gooey Clock on lock screen)
L="$SHARE/plasma/shells/org.reddot.shell"
rm -rf "$L"
mkdir -p "$L/contents"
if [ -f "$SHELLSRC/LockScreenUi.qml" ] \
  && cp -r "$SHELLSRC" "$L/contents/" \
  && python3 "$TOOLS/use_gooey_clock.py" lock "$L/contents/lockscreen/LockScreenUi.qml"; then
  cp "$SRC/desktop/lockscreen/GooeyClock.qml" \
     "$SRC/desktop/plasmoids/org.reddot.gooeyclock/contents/ui/GooeyDigits.qml" \
     "$L/contents/lockscreen/"
  cp "$SRC/desktop/lockscreen/metadata.json" "$L/metadata.json"
  echo "    Lockscreen shell org.reddot.shell built successfully."
else
  echo "    WARNING: LockScreenUi.qml did not match patch; skipping org.reddot.shell."
  rm -rf "$L"
fi

# Icon themes (Tela-circle + Breeze dark status fallback + Colloid app icons)
echo "==> [Red Dot Plasma] Building RedDot-black-dark & RedDot-colloid icon themes..."
(cd "$W/tela" && ./install.sh -d "$W/tela-out" -n RedDot black >/dev/null)
rm -rf "$SHARE/icons/RedDot-black-dark" "$SHARE/icons/RedDot-colloid"
python3 "$TOOLS/unlink_theme.py" "$W/tela-out/RedDot-black-dark" "$SHARE/icons/RedDot-black-dark"
[ ! -d /usr/share/icons/breeze-dark ] \
  || python3 "$TOOLS/fill_status_icons.py" "$SHARE/icons/RedDot-black-dark" /usr/share/icons/breeze-dark >/dev/null
python3 "$TOOLS/colloid_apps.py" "$W/colloid" "$SHARE/icons/RedDot-black-dark" "$SHARE/icons/RedDot-colloid" >/dev/null
install -m 644 "$SRC/desktop/launcher/reddot-launcher.svg" "$SHARE/icons/RedDot-colloid/scalable/apps/reddot-launcher.svg"
command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -f "$SHARE/icons/hicolor" 2>/dev/null || true

# NonDot full-screen launcher (patched + Red Dot UI/icons + monochrome generator)
echo "==> [Red Dot Plasma] Building NonDot launcher..."
P="$SHARE/plasma/plasmoids/io.github.noonios.nondotlauncher"
rm -rf "$P"
mkdir -p "$P"
cp -r "$W/nondot"/{contents,metadata.json,LICENSE} "$P/"
patch -s -d "$P" -p1 < "$SRC/patches/nondot-launcher.patch"
cp -r "$SRC/desktop/launcher/ui/." \
      "$SRC/desktop/plasmoids/org.reddot.gooeyclock/contents/ui/GooeyDigits.qml" \
      "$P/contents/ui/"
python3 "$TOOLS/control_icons.py" "$P/contents/ui/icons"
cp -r "$SRC/desktop/launcher/tools" "$P/contents/"
chmod 755 "$P/contents/tools/mono-theme.py"

# Boot splash (Plymouth), Plasma Login Manager background/colors, and GRUB2 theme
echo "==> [Red Dot Plasma] Generating Plymouth, Plasma Login Manager, and GRUB2 assets..."
mkdir -p "$W/boot-art"
python3 "$TOOLS/make_boot_art.py" "$WORD" "$W/boot-art"

# 1. Plymouth theme
rm -rf "$SHARE/plymouth/themes/red-dot"
mkdir -p "$SHARE/plymouth/themes/red-dot"
cp "$W/boot-art/plymouth/"* "$SHARE/plymouth/themes/red-dot/"
cp "$SRC/system/plymouth/"* "$SHARE/plymouth/themes/red-dot/"
chmod -R u=rwX,go=rX "$SHARE/plymouth/themes/red-dot"

# 2. Plasma Login Manager background (dot-grid + top-left DripShell wordmark) + dark palette
python3 - "$W/boot-art/sddm/background.png" "$W/boot-art/sddm/wordmark.png" "$SRC/login/background.png" <<'PY'
import sys
from PIL import Image
bg = Image.open(sys.argv[1]).convert("RGBA")
wm = Image.open(sys.argv[2]).convert("RGBA")
bg.paste(wm, (48, 44), wm)
bg.convert("RGB").save(sys.argv[3], optimize=True)
PY
python3 "$TOOLS/apply_colors.py" "$SHARE/color-schemes/RedDotDark.colors" "$SRC/login/kdeglobals"
cat >> "$SRC/login/kdeglobals" <<'EOF'

[General]
font=Space Grotesk,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1
menuFont=Space Grotesk,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1
toolBarFont=Space Grotesk,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1
smallestReadableFont=Space Grotesk,9,-1,5,400,0,0,0,0,0,0,0,0,0,0,1
fixed=JetBrains Mono,12,-1,5,400,0,0,0,0,0,0,0,0,0,0,1
EOF

# 3. Pre-built GRUB2 theme (ready for optional host-side `ujust red-dot-grub`)
rm -rf "$SRC/grub-theme"
mkdir -p "$SRC/grub-theme"
cp "$W/boot-art/grub/"* "$SRC/grub-theme/"
cp "$SRC/system/grub/theme.txt" "$SRC/grub-theme/"
if command -v grub2-mkfont >/dev/null; then
  for s in 18 26; do
    grub2-mkfont -n "Space Grotesk" -s "$s" -o "$SRC/grub-theme/grotesk-$s.pf2" "$SHARE/fonts/red-dot/SpaceGrotesk.ttf"
  done
fi

# Ensure helper scripts are executable
chmod 755 /usr/libexec/red-dot-plasma/*.sh

echo "==> [Red Dot Plasma] System image build complete!"

# Red Dot Plasma (DripShell) user commands for Bazzite

# Apply Red Dot Plasma desktop theme, fonts, icons, lock screen, and top-bar/dock/clock layout
red-dot-apply *ARGS:
    /usr/libexec/red-dot-plasma/red-dot-apply.sh {{ARGS}}

# Apply Red Dot Plasma desktop theme while keeping your existing panels
red-dot-apply-keep-panels:
    /usr/libexec/red-dot-plasma/red-dot-apply.sh --no-layout

# Undo Red Dot Plasma user settings and restore your previous KDE configuration
red-dot-undo:
    /usr/libexec/red-dot-plasma/red-dot-undo.sh

# Toggle monochrome app icons (pass: on, off, sync, or state)
red-dot-mono CMD="on":
    python3 /usr/share/plasma/plasmoids/io.github.noonios.nondotlauncher/contents/tools/mono-theme.py {{CMD}}

# Install the optional Red Dot ("DripShell") GRUB2 boot menu theme (touches /boot)
red-dot-grub:
    sudo /usr/libexec/red-dot-plasma/red-dot-grub.sh install

# Remove the Red Dot GRUB2 boot menu theme and restore /etc/default/grub
red-dot-grub-undo:
    sudo /usr/libexec/red-dot-plasma/red-dot-grub.sh uninstall

# DripShell (Red Dot Plasma on Bazzite)

A **BlueBuild** custom image based on `ghcr.io/ublue-os/bazzite:stable` that bakes in [liuymi/red-dot-plasma](https://codeberg.org/liuymi/red-dot-plasma) with the custom dot-matrix wordmark **`DripShell`**, adapted for **Bazzite 45 (Fedora Atomic / KDE Plasma 6.8 + Plasma Login Manager + dracut)**.

## What's included

- **System image (baked into `/usr/share` & initramfs via BlueBuild):**
  - RPM dependencies: `patch`, `python3-numpy`, `python3-pyqt6`, `python3-pillow`, `plymouth-plugin-script`
  - **Plymouth boot & shutdown splash** with the `DripShell` dot-matrix wordmark, pulsing white/red dots, and Space Grotesk font embedded in dracut for LUKS prompts
  - **Plasma Login Manager** configured via `/usr/lib/plasmalogin/defaults.conf` + `tmpfiles.d` with the dot-grid + `DripShell` wordmark background, Red Dot Dark colors, and Space Grotesk font
  - **Desktop assets:** Red Dot Dark/Light color schemes, dot-grid & lock wallpapers, Space Grotesk + JetBrains Mono fonts, Bibata Modern Classic cursor, Tela-circle + Colloid icons (`RedDot-colloid`), NonDot full-screen launcher (with monochrome dock icon toggle), Gooey Clock plasmoid + `org.reddot.shell` lock screen override, KWin 3-finger swipe effect, Konsole profile, fastfetch config, and red-dot bash prompt
  - **Pre-built GRUB2 theme** stored at `/usr/share/red-dot-plasma/grub-theme` for optional host-side installation
- **User commands (`ujust`):**
  - `ujust red-dot-apply` — backs up your KDE settings and applies Red Dot Plasma + top bar, dock, and Gooey Clock layout
  - `ujust red-dot-apply-keep-panels` — applies theme/fonts/icons/lockscreen without touching your panels
  - `ujust red-dot-undo` — restores your backed-up KDE settings
  - `ujust red-dot-mono on|off|sync` — toggles monochrome app icons from the CLI (also available via the launcher button)
  - `ujust red-dot-grub` / `ujust red-dot-grub-undo` — installs or removes the `DripShell` GRUB2 boot menu theme on `/boot/grub2`

---

## Testing in a VM first (recommended)

### 1. Build a bootable VM disk (`qcow2`)

```bash
./scripts/build-vm.sh qcow2
```

This builds `localhost/dripshell:latest` from [recipes/recipe.yml](recipes/recipe.yml) and runs `bootc-image-builder` with [vm-config.toml](vm-config.toml) to produce `output/qcow2/disk.qcow2` with a test user (`tester` / `dripshell`).

> Prefer an installer ISO instead? Run `./scripts/build-vm.sh iso` (requires the `bluebuild` CLI).

### 2. Boot the VM

Open `output/qcow2/disk.qcow2` in **GNOME Boxes** (`flatpak install flathub org.gnome.Boxes`), **virt-manager**, or QEMU:
- Verify the **Plymouth boot splash** (`dripshell` in dots + pulsing red dot).
- Verify the **Plasma Login Manager** screen (dot-grid + `dripshell` wordmark + dark theme).
- Sign in as `tester` / `dripshell`, open Konsole, and run:
  ```bash
  ujust red-dot-apply
  ```
- Log out and back in, then test:
  - **Meta** key → NonDot full-screen launcher + monochrome toggle button
  - **Meta+L** → Gooey Clock lock screen
  - **Konsole** → type a bogus command to see the prompt dot turn red
  - **Optional GRUB theme:** `ujust red-dot-grub` and reboot (tap `Esc` / hold `Shift`)
  - **Undo:** `ujust red-dot-undo`

---

## Rebasing your real PC (after VM testing)

1. Push this directory to a GitHub repository so `.github/workflows/build.yml` builds and publishes `ghcr.io/<your-github-user>/dripshell:latest`.
2. Rebase Bazzite onto your signed image:
   ```bash
   sudo bootc switch ghcr.io/<your-github-user>/dripshell:latest
   # or on rpm-ostree:
   rpm-ostree rebase ostree-image-signed:docker://ghcr.io/<your-github-user>/dripshell:latest
   ```
3. Reboot, then run `ujust red-dot-apply` (and optionally `ujust red-dot-grub`).
4. To roll back anytime, pick the previous Bazzite deployment in GRUB or run `rpm-ostree rollback`.

#!/usr/bin/env bash
# Builds the DripShell Bazzite image locally and generates a VM-ready qcow2 disk
# (or installer ISO) so you can test everything safely in a VM first.
#
# Usage:
#   ./scripts/build-vm.sh build        # Build container image locally (localhost/dripshell:latest)
#   ./scripts/build-vm.sh qcow2        # Build image + generate output/qcow2/disk.qcow2 (recommended for VMs)
#   ./scripts/build-vm.sh iso          # Build image + generate output/dripshell.iso
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
MODE="${1:-qcow2}"
IMAGE="localhost/dripshell:latest"

build_image() {
  echo "==> Building $IMAGE from recipes/recipe.yml..."
  if command -v bluebuild >/dev/null 2>&1; then
    sudo bluebuild build "$ROOT/recipes/recipe.yml"
  else
    echo "Tip: install the BlueBuild CLI for the smoothest local builds:"
    echo "  bash <(curl -s https://raw.githubusercontent.com/blue-build/cli/main/install.sh)"
    echo ""
    echo "==> Generating Containerfile with bluebuild CLI container..."
    rm -f "$ROOT/Containerfile.generated"
    podman run --rm \
      --security-opt label=disable \
      -v "$ROOT:/workspace" \
      -w /workspace \
      ghcr.io/blue-build/cli:latest \
      bluebuild generate recipes/recipe.yml --output Containerfile.generated
    [ -s "$ROOT/Containerfile.generated" ] || { echo "Error: failed to generate Containerfile.generated" >&2; exit 1; }
    echo "==> Building rootful podman image ($IMAGE) so bootc-image-builder can read it..."
    sudo podman build -t "$IMAGE" -f "$ROOT/Containerfile.generated" "$ROOT"
  fi
}

build_qcow2() {
  mkdir -p "$ROOT/output"
  echo "==> Generating VM disk image (output/qcow2/disk.qcow2) via bootc-image-builder..."
  sudo podman run \
    --rm -it --privileged \
    --pull=newer \
    --security-opt label=type:unconfined_t \
    -v "$ROOT/vm-config.toml:/config.toml:ro" \
    -v "$ROOT/output:/output" \
    -v /var/lib/containers/storage:/var/lib/containers/storage \
    quay.io/centos-bootc/bootc-image-builder:latest \
    --type qcow2 \
    --local \
    "$IMAGE"

  sudo chown -R "$(id -u):$(id -g)" "$ROOT/output"

  echo ""
  echo "==> Done! VM disk is at: $ROOT/output/qcow2/disk.qcow2"
  echo "    Test login: user 'tester', password 'dripshell'"
  echo "    Once logged into KDE inside the VM, run:"
  echo "      ujust red-dot-apply"
  echo "    (and optionally: ujust red-dot-grub)"
}

build_iso() {
  mkdir -p "$ROOT/output"
  echo "==> Generating installer ISO (output/dripshell.iso)..."
  sudo bluebuild generate-iso --iso-name "$ROOT/output/dripshell.iso" recipe "$ROOT/recipes/recipe.yml"
  echo "==> Done! Installer ISO is at: $ROOT/output/dripshell.iso"
}

case "$MODE" in
  build) build_image ;;
  qcow2) build_image && build_qcow2 ;;
  iso)   build_iso ;;
  *) echo "Usage: $0 [build|qcow2|iso]" >&2; exit 1 ;;
esac

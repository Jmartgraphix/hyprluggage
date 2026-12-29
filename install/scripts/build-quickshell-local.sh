#!/bin/bash
# Build and install quickshell 0.3.2 linked to the system Qt (e.g. 6.12.1).
# Use when the distro package warns about Qt 6.12.0 vs 6.12.1.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="${QUICKSHELL_SRC:-$HOME/src/quickshell}"
PKG="$ROOT/install/packaging/quickshell/PKGBUILD"

die() { printf '%s\n' "$*" >&2; exit 1; }

[[ -f "$PKG" ]] || die "Missing $PKG (run from a hyprluggage checkout)"

command -v makepkg >/dev/null 2>&1 || die "makepkg not found (install base-devel)"

printf '%s\n' "Installing build dependencies (sudo)..."
sudo pacman -S --needed --noconfirm \
	base-devel cmake ninja cli11 qt6-shadertools spirv-tools vulkan-headers wayland-protocols

mkdir -p "$SRC"
cp "$PKG" "$SRC/PKGBUILD"

cd "$SRC"
makepkg -Cfi

printf '%s\n' "Installed. Verify with:"
printf '%s\n' "  strings /usr/bin/quickshell | rg '6\\.12'"
printf '%s\n' "  systemctl --user restart hyprluggage-shell"
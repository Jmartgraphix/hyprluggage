#!/bin/bash
# Build the GTK color-reload modules into ~/.local/lib/hyprluggage.
# Running GTK apps load them through GTK_MODULES and pick up colors.css
# without being restarted.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$ROOT/install/gtk"
PREFIX="${HYPRLUGGAGE_GTK_MODULE_DIR:-$HOME/.local/lib/hyprluggage}"

need_build() {
	local out="$1" src="$2"
	[[ -f "$out" && "$out" -nt "$src" ]] && return 1
	return 0
}

build_one() {
	local pc="$1" src="$2" out="$3"
	pkg-config --exists "$pc" || return 0
	command -v cc >/dev/null || return 0
	mkdir -p "$(dirname "$out")"
	need_build "$out" "$src" || return 0
	# shellcheck disable=SC2046
	cc -shared -fPIC -O2 -o "$out" "$src" $(pkg-config --cflags --libs "$pc")
}

build_one gtk+-3.0 \
	"$SRC/hyprluggage-color-reload-gtk3.c" \
	"$PREFIX/gtk-3.0/3.0.0/modules/libhyprluggage-color-reload.so"

# Some GTK3 builds also look beside the unversioned modules dir.
if [[ -f "$PREFIX/gtk-3.0/3.0.0/modules/libhyprluggage-color-reload.so" ]]; then
	mkdir -p "$PREFIX/gtk-3.0/modules"
	ln -sfn "../3.0.0/modules/libhyprluggage-color-reload.so" \
		"$PREFIX/gtk-3.0/modules/libhyprluggage-color-reload.so"
fi

build_one gtk4 \
	"$SRC/hyprluggage-color-reload-gtk4.c" \
	"$PREFIX/gtk-4.0/4.0.0/modules/libhyprluggage-color-reload.so"

if [[ -f "$PREFIX/gtk-4.0/4.0.0/modules/libhyprluggage-color-reload.so" ]]; then
	mkdir -p "$PREFIX/gtk-4.0/modules"
	ln -sfn "../4.0.0/modules/libhyprluggage-color-reload.so" \
		"$PREFIX/gtk-4.0/modules/libhyprluggage-color-reload.so"
fi

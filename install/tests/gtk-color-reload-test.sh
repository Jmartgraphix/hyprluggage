#!/bin/bash
# GTK color-reload leftovers: GTK4 module gone, no gsettings theme flip.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fails=0
fail() { echo "FAIL: $*" >&2; fails=$((fails + 1)); }
ok() { echo "OK: $*"; }

if [[ -e "$ROOT/install/gtk/hyprluggage-color-reload-gtk4.c" ]]; then
	fail "install/gtk/hyprluggage-color-reload-gtk4.c should be gone"
else
	ok "GTK4 color-reload source is gone"
fi

if grep -q 'gsettings set' "$ROOT/install/themes/hooks/10-gtk.sh"; then
	fail "10-gtk.sh still flips the GTK theme with gsettings"
else
	ok "10-gtk.sh has no gsettings set"
fi

if grep -q 'gtk-4.0' "$ROOT/install/themes/hooks/10-gtk.sh" && grep -q 'colors.css' "$ROOT/install/themes/hooks/10-gtk.sh"; then
	ok "10-gtk.sh still links gtk-4.0 colors.css"
else
	fail "10-gtk.sh should keep the gtk-4.0 colors.css symlink"
fi

if grep -q 'GTK_MODULES' "$ROOT/.config/hypr/envs.lua" && grep -q 'libhyprluggage-color-reload.so' "$ROOT/.config/hypr/envs.lua"; then
	ok "envs.lua loads the GTK3 module only when the .so exists"
else
	fail "envs.lua should gate GTK_MODULES on the built .so"
fi

if (( fails )); then
	echo "$fails failed"
	exit 1
fi
echo "all checks passed"

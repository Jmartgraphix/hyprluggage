#!/bin/bash
# hyprluggage appimage install/list/remove. Dummy file, fake HOME, no FUSE.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
HELPER="$ROOT/install/appimage.sh"
CLI="$ROOT/install/themes/hyprluggage"

T="$(mktemp -d /tmp/v342-appimage-test-XXXXXX)"
trap 'rm -rf "$T"' EXIT
H="$T/home"
fails=0
fail() { echo "FAIL: $*" >&2; fails=$((fails + 1)); }
ok() { echo "OK: $*"; }

mkdir -p "$H"
dummy="$T/widget_1.0.AppImage"
cat >"$dummy" <<'EOF'
#!/bin/bash
if [[ "${1:-}" == --appimage-extract ]]; then
	exit 1
fi
exit 0
EOF
chmod +x "$dummy"

errlog="$T/err"
status=0
HOME="$H" APPIMAGE_FUSE2=missing bash "$HELPER" install "$dummy" >"$T/out" 2>"$errlog" || status=$?
[[ "$status" -eq 0 ]] || fail "install exit $status"
[[ ! -e "$dummy" ]] || fail "source was not moved"
[[ -x "$H/Applications/widget_1.0.AppImage" ]] || fail "payload missing or not executable"
[[ -L "$H/.local/bin/widget" ]] || fail "bin link missing"
[[ "$(readlink -f "$H/.local/bin/widget")" == "$H/Applications/widget_1.0.AppImage" ]] || fail "bin link target"
grep -q '^Exec=widget %f' "$H/.local/share/applications/widget.desktop" || fail "desktop exec"
grep -q 'could not extract an icon' "$errlog" || fail "extract warning missing: $(cat "$errlog")"
grep -q 'FUSE2 is not installed' "$errlog" || fail "fuse warning missing: $(cat "$errlog")"
[[ ! -e "$H/.config/omarchy" ]] || fail "created omarchy on install"
ok "install"

list=$(HOME="$H" bash "$HELPER" list)
[[ "$list" == "widget $H/Applications/widget_1.0.AppImage" ]] || fail "list: $list"
ok "list"

# The CLI exposes the same subcommand.
cli_list=$(HOME="$H" APPIMAGE_FUSE2=present bash "$CLI" appimage list)
[[ "$cli_list" == "$list" ]] || fail "cli list: $cli_list"
ok "cli"

HOME="$H" bash "$HELPER" remove widget
[[ ! -e "$H/.local/bin/widget" ]] || fail "symlink remains"
[[ ! -e "$H/Applications/widget_1.0.AppImage" ]] || fail "payload remains"
[[ ! -e "$H/.local/share/applications/widget.desktop" ]] || fail "desktop remains"
[[ ! -e "$H/.config/omarchy" ]] || fail "created omarchy on remove"
ok "remove"

# A regular ~/.local/bin/omacal (official installer) is not replaced.
mkdir -p "$H/.local/bin" "$H/Downloads"
printf '#!/bin/bash\nexit 0\n' >"$H/.local/bin/omacal"
chmod +x "$H/.local/bin/omacal"
official="$T/omacal_6.12.0_amd64.AppImage"
printf '#!/bin/bash\nexit 1\n' >"$official"
chmod +x "$official"
status=0
HOME="$H" APPIMAGE_FUSE2=present bash "$HELPER" install "$official" omacal >"$T/out" 2>"$errlog" || status=$?
[[ "$status" -ne 0 ]] || fail "official binary was not refused"
[[ -f "$official" ]] || fail "refused install still moved the file"
[[ -f "$H/.local/bin/omacal" && ! -L "$H/.local/bin/omacal" ]] || fail "official binary was replaced"
[[ ! -e "$H/.config/omarchy" ]] || fail "created omarchy on refuse"
ok "refuse official binary"

[[ "$fails" -eq 0 ]] || exit 1
echo "all good"

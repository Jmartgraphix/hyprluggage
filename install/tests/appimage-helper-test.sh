#!/bin/bash
# hyprluggage appimage install/list/remove/update. Dummy files, fake HOME, no FUSE.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
HELPER="$ROOT/install/appimage.sh"
CLI="$ROOT/install/themes/hyprluggage"
COMPLETION="$ROOT/.config/fish/completions/hyprluggage.fish"

T="$(mktemp -d /tmp/appimage-feedback-test-XXXXXX)"
trap 'rm -rf "$T"' EXIT
H="$T/home"
fails=0
fail() { echo "FAIL: $*" >&2; fails=$((fails + 1)); }
ok() { echo "OK: $*"; }

mkdir -p "$H"
dummy() { # $1 path, optional extra body
	cat >"$1" <<EOF
#!/bin/bash
if [[ "\${1:-}" == --appimage-extract ]]; then
	exit 1
fi
exit 0
${2:-}
EOF
	chmod +x "$1"
}

errlog="$T/err"
out="$T/out"
dummy "$T/widget_1.0.AppImage"
status=0
HOME="$H" APPIMAGE_FUSE2=missing bash "$HELPER" install "$T/widget_1.0.AppImage" >"$out" 2>"$errlog" || status=$?
[[ "$status" -eq 0 ]] || fail "install exit $status"
[[ ! -e "$T/widget_1.0.AppImage" ]] || fail "source was not moved"
[[ -x "$H/Applications/widget_1.0.AppImage" ]] || fail "payload missing or not executable"
[[ -L "$H/.local/bin/widget" ]] || fail "bin link missing"
[[ "$(readlink -f "$H/.local/bin/widget")" == "$H/Applications/widget_1.0.AppImage" ]] || fail "bin link target"
grep -q '^Exec=widget %f' "$H/.local/share/applications/widget.desktop" || fail "desktop exec"
grep -q 'could not extract an icon' "$errlog" || fail "extract warning missing: $(cat "$errlog")"
grep -q 'FUSE2 is not installed' "$errlog" || fail "fuse warning missing: $(cat "$errlog")"
grep -q '\[OK\] Installed widget' "$out" || fail "install success line: $(cat "$out")"
grep -q "AppImage: $H/Applications/widget_1.0.AppImage" "$out" || fail "install appimage path"
grep -q "Command:  $H/.local/bin/widget" "$out" || fail "install command path"
grep -q "Desktop:  $H/.local/share/applications/widget.desktop" "$out" || fail "install desktop path"
[[ ! -e "$H/.config/omarchy" ]] || fail "created omarchy on install"
ok "install"

list=$(HOME="$H" bash "$HELPER" list)
[[ "$list" == "widget $H/Applications/widget_1.0.AppImage" ]] || fail "list: $list"
ok "list"

cli_list=$(HOME="$H" APPIMAGE_FUSE2=present bash "$CLI" appimage list 2>/dev/null)
[[ "$cli_list" == "$list" ]] || fail "cli list: $cli_list"
ok "cli"

status=0
HOME="$H" APPIMAGE_FUSE2=present bash "$HELPER" install "$H/Applications/widget_1.0.AppImage" widget >"$out" 2>"$errlog" || status=$?
[[ "$status" -eq 0 ]] || fail "reinstall exit $status"
grep -q '\[OK\] Already installed widget' "$out" || fail "reinstall line: $(cat "$out")"
[[ -x "$H/Applications/widget_1.0.AppImage" ]] || fail "reinstall removed the payload"
ok "already installed"

status=0
HOME="$H" bash "$HELPER" remove widget >"$out" 2>"$errlog" || status=$?
[[ "$status" -eq 0 ]] || fail "remove exit $status"
grep -q '\[OK\] Removed widget' "$out" || fail "remove line: $(cat "$out")"
[[ ! -e "$H/.local/bin/widget" ]] || fail "symlink remains"
[[ ! -e "$H/Applications/widget_1.0.AppImage" ]] || fail "payload remains"
[[ ! -e "$H/.local/share/applications/widget.desktop" ]] || fail "desktop remains"
[[ ! -e "$H/.config/omarchy" ]] || fail "created omarchy on remove"
ok "remove"

status=0
HOME="$H" bash "$HELPER" remove widget >"$out" 2>"$errlog" || status=$?
[[ "$status" -eq 0 ]] || fail "second remove exit $status"
grep -q 'widget is not installed with hyprluggage appimage' "$errlog" || fail "second remove stderr: $(cat "$errlog")"
grep -q '\[OK\]' "$out" && fail "second remove printed success: $(cat "$out")"
[[ ! -e "$H/.config/omarchy" ]] || fail "created omarchy on second remove"
ok "remove missing"

list_out=$(HOME="$H" bash "$HELPER" list 2>"$errlog")
[[ -z "$list_out" ]] || fail "empty list stdout: $list_out"
grep -q 'No user AppImages installed.' "$errlog" || fail "empty list stderr: $(cat "$errlog")"
ok "empty list"

mkdir -p "$H/.local/bin"
printf '#!/bin/bash\nexit 0\n' >"$H/.local/bin/omacal"
chmod +x "$H/.local/bin/omacal"
official="$T/omacal_6.12.0_amd64.AppImage"
dummy "$official"
status=0
HOME="$H" APPIMAGE_FUSE2=present bash "$HELPER" install "$official" omacal >"$out" 2>"$errlog" || status=$?
[[ "$status" -ne 0 ]] || fail "official binary was not refused"
[[ -f "$official" ]] || fail "refused install still moved the file"
[[ -f "$H/.local/bin/omacal" && ! -L "$H/.local/bin/omacal" ]] || fail "official binary was replaced"
grep -q '\[OK\]' "$out" && fail "refused install printed success: $(cat "$out")"
[[ ! -e "$H/.config/omarchy" ]] || fail "created omarchy on refuse"
ok "refuse official binary"

grep -q 'complete -c hyprluggage' "$COMPLETION" || fail "completion file missing complete"
grep -q 'appimage' "$COMPLETION" || fail "completion missing appimage"
for word in install list remove update; do
	grep -q "$word" "$COMPLETION" || fail "completion missing $word"
done
ok "completion file"

[[ "$fails" -eq 0 ]] || exit 1
echo "all good"

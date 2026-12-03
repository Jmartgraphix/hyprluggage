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

# Different filename: 1.0 is removed, the command name stays widget.
dummy "$T/widget_1.0.AppImage"
status=0
HOME="$H" APPIMAGE_FUSE2=present bash "$HELPER" install "$T/widget_1.0.AppImage" widget >"$out" 2>"$errlog" || status=$?
[[ "$status" -eq 0 ]] || fail "update setup install exit $status"
dummy "$T/widget_2.0.AppImage" "# v2"
status=0
HOME="$H" APPIMAGE_FUSE2=present bash "$HELPER" update "$T/widget_2.0.AppImage" widget >"$out" 2>"$errlog" || status=$?
[[ "$status" -eq 0 ]] || fail "update exit $status ($(cat "$errlog"))"
[[ "$(readlink -f "$H/.local/bin/widget")" == "$H/Applications/widget_2.0.AppImage" ]] || fail "update link"
[[ ! -e "$H/Applications/widget_1.0.AppImage" ]] || fail "old payload remains"
[[ ! -e "$T/widget_2.0.AppImage" ]] || fail "update did not consume the download"
grep -q '\[OK\] Updated widget' "$out" || fail "update line: $(cat "$out")"
grep -q "Previous: $H/Applications/widget_1.0.AppImage (removed)" "$out" || fail "previous line: $(cat "$out")"
grep -q 'Installed with hyprluggage appimage' "$H/.local/share/applications/widget.desktop" || fail "desktop marker"
grep -q '^Exec=widget %f' "$H/.local/share/applications/widget.desktop" || fail "desktop exec after update"
[[ ! -e "$H/.config/omarchy" ]] || fail "created omarchy on update"
ok "update new filename"

# Same basename, different contents. The path stays.
mkdir -p "$T/again"
printf '#!/bin/bash\nexit 1\n# v9\n' >"$T/again/widget_2.0.AppImage"
chmod +x "$T/again/widget_2.0.AppImage"
status=0
HOME="$H" APPIMAGE_FUSE2=present bash "$HELPER" update "$T/again/widget_2.0.AppImage" widget >"$out" 2>"$errlog" || status=$?
[[ "$status" -eq 0 ]] || fail "same-name update exit $status ($(cat "$errlog"))"
[[ "$(readlink -f "$H/.local/bin/widget")" == "$H/Applications/widget_2.0.AppImage" ]] || fail "same-name path changed"
grep -q '# v9' "$H/Applications/widget_2.0.AppImage" || fail "same-name contents were not replaced"
grep -q '\[OK\] Updated widget' "$out" || fail "same-name line: $(cat "$out")"
grep -q 'Previous:' "$out" && fail "same-name printed Previous: $(cat "$out")"
ok "update same filename"

sum_before=$(sha256sum "$H/Applications/widget_2.0.AppImage")
status=0
HOME="$H" APPIMAGE_FUSE2=present bash "$HELPER" update "$H/Applications/widget_2.0.AppImage" widget >"$out" 2>"$errlog" || status=$?
[[ "$status" -eq 0 ]] || fail "already update exit $status"
grep -q '\[OK\] Already installed widget' "$out" || fail "already update line: $(cat "$out")"
[[ "$(sha256sum "$H/Applications/widget_2.0.AppImage")" == "$sum_before" ]] || fail "already update changed the file"
ok "update already current"

dummy "$T/nope_1.0.AppImage"
status=0
HOME="$H" APPIMAGE_FUSE2=present bash "$HELPER" update "$T/nope_1.0.AppImage" nope >"$out" 2>"$errlog" || status=$?
[[ "$status" -eq 1 ]] || fail "missing update exit $status"
grep -q 'nope is not installed with hyprluggage appimage' "$errlog" || fail "missing update stderr: $(cat "$errlog")"
[[ -f "$T/nope_1.0.AppImage" ]] || fail "missing update consumed the file"
status=0
HOME="$H" APPIMAGE_FUSE2=present bash "$HELPER" update "$T/nope_1.0.AppImage" >"$out" 2>"$errlog" || status=$?
[[ "$status" -eq 1 ]] || fail "derived missing update exit $status"
grep -q 'Pass the installed name:' "$errlog" || fail "derived hint missing: $(cat "$errlog")"
ok "update not installed"

dummy "$T/omacal_2.0.AppImage"
status=0
HOME="$H" APPIMAGE_FUSE2=present bash "$HELPER" update "$T/omacal_2.0.AppImage" omacal >"$out" 2>"$errlog" || status=$?
[[ "$status" -eq 1 ]] || fail "official update exit $status"
[[ -f "$H/.local/bin/omacal" && ! -L "$H/.local/bin/omacal" ]] || fail "official update replaced the binary"
[[ -f "$T/omacal_2.0.AppImage" ]] || fail "official update moved the new file"
grep -q 'Left it alone' "$errlog" || fail "official update stderr: $(cat "$errlog")"
ok "update leaves official binary"

dummy "$T/gadget_1.0.AppImage" "# gadget"
status=0
HOME="$H" APPIMAGE_FUSE2=present bash "$HELPER" install "$T/gadget_1.0.AppImage" gadget >"$out" 2>"$errlog" || status=$?
[[ "$status" -eq 0 ]] || fail "gadget install exit $status"
gadget_sum=$(sha256sum "$H/Applications/gadget_1.0.AppImage")
dummy "$T/widget_3.0.AppImage" "# v3"
status=0
HOME="$H" APPIMAGE_FUSE2=present bash "$HELPER" update "$T/widget_3.0.AppImage" widget >"$out" 2>"$errlog" || status=$?
[[ "$status" -eq 0 ]] || fail "widget 3 update exit $status"
[[ "$(readlink -f "$H/.local/bin/gadget")" == "$H/Applications/gadget_1.0.AppImage" ]] || fail "gadget link changed"
[[ "$(sha256sum "$H/Applications/gadget_1.0.AppImage")" == "$gadget_sum" ]] || fail "gadget payload changed"
[[ -e "$H/Applications/gadget_1.0.AppImage" ]] || fail "gadget payload removed"
ok "update leaves the other app"

dummy "$T/gadget_1.0.AppImage" "# not gadget"
status=0
HOME="$H" APPIMAGE_FUSE2=present bash "$HELPER" update "$T/gadget_1.0.AppImage" widget >"$out" 2>"$errlog" || status=$?
[[ "$status" -eq 1 ]] || fail "foreign dest update exit $status"
[[ -f "$T/gadget_1.0.AppImage" ]] || fail "foreign dest update consumed the file"
[[ "$(readlink -f "$H/.local/bin/widget")" == "$H/Applications/widget_3.0.AppImage" ]] || fail "widget changed on refused update"
[[ "$(readlink -f "$H/.local/bin/gadget")" == "$H/Applications/gadget_1.0.AppImage" ]] || fail "gadget changed on refused update"
[[ "$(sha256sum "$H/Applications/gadget_1.0.AppImage")" == "$gadget_sum" ]] || fail "gadget contents replaced"
ok "update refuses another app's filename"

# A process holding the payload open stops the swap, and stays alive.
exec 8<"$H/Applications/widget_3.0.AppImage"
dummy "$T/widget_4.0.AppImage" "# v4"
status=0
HOME="$H" APPIMAGE_FUSE2=present bash "$HELPER" update "$T/widget_4.0.AppImage" widget >"$out" 2>"$errlog" || status=$?
[[ "$status" -eq 1 ]] || fail "busy update exit $status"
grep -q 'quit widget' "$errlog" || fail "busy update stderr: $(cat "$errlog")"
[[ -f "$T/widget_4.0.AppImage" ]] || fail "busy update consumed the file"
[[ -e /proc/$$ ]] || fail "busy update killed the holder"
exec 8<&-
ok "update refuses a running app"

# If ~/.local/share/applications is gone, update still rewrites the desktop entry.
dummy "$T/widget_5.0.AppImage" "# v5"
rm -rf "$H/.local/share/applications"
status=0
HOME="$H" APPIMAGE_FUSE2=present bash "$HELPER" update "$T/widget_5.0.AppImage" widget >"$out" 2>"$errlog" || status=$?
[[ "$status" -eq 0 ]] || fail "missing desktop dir update exit $status ($(cat "$errlog"))"
grep -q '\[OK\] Updated widget' "$out" || fail "missing desktop dir update line: $(cat "$out")"
[[ "$(readlink -f "$H/.local/bin/widget")" == "$H/Applications/widget_5.0.AppImage" ]] || fail "missing desktop dir payload"
grep -q 'Installed with hyprluggage appimage' "$H/.local/share/applications/widget.desktop" || fail "desktop entry was not recreated"
[[ ! -e "$H/.config/omarchy" ]] || fail "created omarchy on missing desktop dir"
ok "update recreates missing desktop dir"

grep -q 'complete -c hyprluggage' "$COMPLETION" || fail "completion file missing complete"
grep -q 'appimage' "$COMPLETION" || fail "completion missing appimage"
for word in install list remove update; do
	grep -q "$word" "$COMPLETION" || fail "completion missing $word"
done
ok "completion file"

if command -v fish >/dev/null; then
	fake="/tmp/appimage-completion-home"
	rm -rf "$fake"
	mkdir -p "$fake/Downloads/sub"
	touch "$fake/Downloads/CurseForge-1.0.AppImage" "$fake/Downloads/widget.appimage" "$fake/Downloads/notes.txt"
	# Fish must see $HOME and the leading ~/. Bash would expand both
	# before fish runs, and the completion text would no longer match.
	# shellcheck disable=SC2016,SC2088
	fish_out=$(
		HYPRLUGGAGE_COMPLETIONS="$COMPLETION" HOME="$fake" fish --no-config -c '
			source $HYPRLUGGAGE_COMPLETIONS
			echo "=== slash ==="
			complete -C "hyprluggage appimage install ~/Downloads/"
			echo "=== curse ==="
			complete -C "hyprluggage appimage install ~/Downloads/Curse"
			echo "=== update ==="
			complete -C "hyprluggage appimage update ~/Downloads/"
			echo "=== absolute ==="
			complete -C "hyprluggage appimage install $HOME/Downloads/"
			echo "=== top ==="
			complete -C "hyprluggage update ~/Downloads/"
			echo "=== actions ==="
			complete -C "hyprluggage appimage "
		'
	)
	slash=${fish_out#*$'=== slash ==='}; slash=${slash%%$'=== curse ==='*}
	curse=${fish_out#*$'=== curse ==='}; curse=${curse%%$'=== update ==='*}
	update=${fish_out#*$'=== update ==='}; update=${update%%$'=== absolute ==='*}
	absolute=${fish_out#*$'=== absolute ==='}; absolute=${absolute%%$'=== top ==='*}
	top=${fish_out#*$'=== top ==='}; top=${top%%$'=== actions ==='*}
	actions=${fish_out#*$'=== actions ==='}
	# The completion keeps a literal ~/ prefix. These patterns match that text.
	# shellcheck disable=SC2088
	want_curse='~/Downloads/CurseForge-1.0.AppImage'
	# shellcheck disable=SC2088
	want_widget='~/Downloads/widget.appimage'
	printf '%s' "$slash" | grep -F -q "$want_curse" || fail "tilde slash missed CurseForge: $slash"
	printf '%s' "$slash" | grep -F -q "$want_widget" || fail "tilde slash missed widget: $slash"
	printf '%s' "$slash" | grep -q 'notes.txt' && fail "tilde slash offered notes.txt"
	printf '%s' "$curse" | grep -F -q "$want_curse" || fail "tilde prefix missed CurseForge: $curse"
	printf '%s' "$update" | grep -F -q "$want_curse" || fail "update tilde missed CurseForge: $update"
	printf '%s' "$absolute" | grep -q "$fake/Downloads/CurseForge-1.0.AppImage" || fail "absolute slash missed CurseForge: $absolute"
	printf '%s' "$absolute" | grep -q 'notes.txt' && fail "absolute slash offered notes.txt"
	printf '%s' "$top" | grep -q 'AppImage' && fail "top-level update offered an AppImage: $top"
	printf '%s' "$actions" | grep -q '^install' || fail "actions missing install"
	printf '%s' "$actions" | grep -q '^update' || fail "actions missing update"
	rm -rf "$fake"
	ok "fish path completion"
else
	ok "fish path completion skipped"
fi

[[ "$fails" -eq 0 ]] || exit 1
echo "all good"

#!/bin/bash
# omacal-open resolves OmaCal by path. Fake HOME, no GUI.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
OPEN="$ROOT/.config/hypr/scripts/omacal-open"

T="$(mktemp -d /tmp/v342-omacal-open-XXXXXX)"
trap 'rm -rf "$T"' EXIT
H="$T/home"
LOG="$T/launch.log"
BIN="$T/bin"
fails=0
fail() { echo "FAIL: $*" >&2; fails=$((fails + 1)); }
ok() { echo "OK: $*"; }

reset_home() {
	rm -rf "$H" "$LOG" "$BIN"
	mkdir -p "$H/.config/hypr/scripts" "$H/.local/bin" "$H/Applications" "$BIN"
	cat >"$H/.config/hypr/scripts/hyprluggage-dir" <<EOF
#!/bin/bash
printf '%s\n' '$ROOT'
EOF
	chmod +x "$H/.config/hypr/scripts/hyprluggage-dir"
	cat >"$H/.config/hypr/scripts/launch-webapp" <<EOF
#!/bin/bash
printf 'webapp %s\n' "\$*" >> '$LOG'
EOF
	chmod +x "$H/.config/hypr/scripts/launch-webapp"
	cat >"$BIN/uwsm" <<EOF
#!/bin/bash
printf 'uwsm %s\n' "\$*" >> '$LOG'
EOF
	chmod +x "$BIN/uwsm"
}

dummy() { # $1 path. Records the path it was started as.
	cat >"$1" <<EOF
#!/bin/bash
printf '%s\n' "\$0" >> '$LOG'
EOF
	chmod +x "$1"
}

run_open() {
	: >"$LOG"
	HOME="$H" \
		PATH="$BIN:/usr/bin:/bin" \
		OMACAL_NO_SYSTEM=1 \
		OMACAL_PIDS="" \
		OMACAL_NO_UWSM=1 \
		env -u OMACAL_LAUNCHER \
		bash "$OPEN" "$@"
}

no_omarchy() { [[ ! -e "$H/.config/omarchy" ]] || fail "$1: created ~/.config/omarchy"; }

reset_home
dummy "$H/.local/bin/omacal"
run_open
grep -qx "$H/.local/bin/omacal" "$LOG" || fail "local bin: log=$(cat "$LOG")"
grep -q webapp "$LOG" && fail "local bin used the webapp"
no_omarchy "local bin"
ok "local bin"

reset_home
dummy "$H/Applications/omacal_6.12.0_amd64.AppImage"
run_open
grep -qx "$H/Applications/omacal_6.12.0_amd64.AppImage" "$LOG" || fail "appimage: log=$(cat "$LOG")"
grep -q webapp "$LOG" && fail "appimage used the webapp"
no_omarchy "appimage"
ok "appimage"

reset_home
dummy "$BIN/omacal"
run_open
grep -qx "$BIN/omacal" "$LOG" || fail "PATH: log=$(cat "$LOG")"
no_omarchy "PATH"
ok "PATH binary"

reset_home
run_open --fallback
grep -qx 'webapp https://calendar.google.com' "$LOG" || fail "fallback: log=$(cat "$LOG")"
no_omarchy "fallback"
ok "fallback"

reset_home
# uwsm is on PATH and OMACAL_NO_UWSM is unset. Nothing is installed, so neither runs.
: >"$LOG"
status=0
HOME="$H" \
	PATH="$BIN:/usr/bin:/bin" \
	OMACAL_NO_SYSTEM=1 \
	OMACAL_PIDS="" \
	env -u OMACAL_LAUNCHER -u OMACAL_NO_UWSM \
	bash "$OPEN" || status=$?
[[ "$status" -eq 0 ]] || fail "no flag: exit $status"
[[ ! -s "$LOG" ]] || fail "no flag wrote $(cat "$LOG")"
no_omarchy "no flag"
ok "nothing installed"

[[ "$fails" -eq 0 ]] || exit 1
echo "all good"

#!/bin/bash
# hypr-shell, hypr-shell-run, resident hypr-qs-theme, and unit checks.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
IPC="$ROOT/.local/bin/hypr-shell"
RUN="$ROOT/.local/bin/hypr-shell-run"
QS_THEME="$ROOT/.local/bin/hypr-qs-theme"
HOOK="$ROOT/install/themes/hooks/70-quickshell.sh"
UNIT="$ROOT/.config/systemd/user/hyprluggage-shell.service"
SHELL_QML="$ROOT/.config/quickshell/hyprluggage/shell.qml"
HOST_QML="$ROOT/.config/quickshell/hyprluggage/ShellHost.qml"
TARGET="$ROOT/.config/systemd/user/hyprluggage-session.target"

T="$(mktemp -d /tmp/quickshell-shell-test-XXXXXX)"
trap 'rm -rf "$T"' EXIT
H="$T/home"
fails=0
fail() { echo "FAIL: $*" >&2; fails=$((fails + 1)); }
ok() { echo "OK: $*"; }

mkdir -p "$H/.config/hypr/scripts" "$H/.config/hyprluggage" "$H/.local/state/hyprluggage" \
	"$H/.local/bin" "$T/bin" "$T/runtime" "$T/stubbin"

for f in /usr/bin/* /bin/*; do
	base=$(basename "$f")
	[[ "$base" == quickshell || "$base" == socat ]] && continue
	[[ -e "$T/bin/$base" ]] && continue
	ln -s "$f" "$T/bin/$base" 2>/dev/null || true
done
PATH_STUB="$T/bin"

# ── hypr-shell: no pidfile ───────────────────────────────────────────────
rm -f "$T/runtime/hyprluggage-shell.pid"
if HOME="$H" XDG_RUNTIME_DIR="$T/runtime" PATH="$PATH_STUB" bash "$IPC" shell ping 2>/dev/null; then
	fail "hypr-shell shell ping without pidfile exited 0"
else
	status=$?
	[[ "$status" -eq 1 ]] && ok "hypr-shell ping exits 1 without pidfile" || fail "hypr-shell ping exit $status"
fi
if HOME="$H" XDG_RUNTIME_DIR="$T/runtime" PATH="$PATH_STUB" bash "$IPC" -q shell ping 2>/dev/null; then
	ok "hypr-shell -q ping exits 0 silently without pidfile"
else
	fail "hypr-shell -q ping should exit 0"
fi

# ── hypr-shell: unrelated live process ───────────────────────────────────
printf '%s\n' "$$" >"$T/runtime/hyprluggage-shell.pid"
if HOME="$H" XDG_RUNTIME_DIR="$T/runtime" PATH="$PATH_STUB" bash "$IPC" shell ping 2>/dev/null; then
	fail "hypr-shell accepted unrelated pidfile"
else
	ok "hypr-shell rejects pidfile without resident environ"
fi

# ── stub quickshell for ipc fallback ─────────────────────────────────────
cat >"$T/stubbin/quickshell" <<'EOF'
#!/bin/bash
# stub quickshell ipc
if [[ "${1:-}" == ipc ]]; then
	shift
	# --pid <pid> call -- shell ping
	shift 2 # --pid and pid
	shift   # call
	shift   # --
	target="${1:-}"
	method="${2:-}"
	if [[ "$target" == shell && "$method" == ping ]]; then
		printf 'ok\n'
		exit 0
	fi
	printf 'Target not found.\n'
	exit 0
fi
exit 0
EOF
chmod +x "$T/stubbin/quickshell"

cat >"$T/stubbin/socat" <<'EOF'
#!/bin/bash
# default: fall through to quickshell (simulate no socat success)
exit 1
EOF
chmod +x "$T/stubbin/socat"

HYPRLUGGAGE_QS_MODE=resident sleep 60 &
fake_pid=$!
printf '%s\n' "$fake_pid" >"$T/runtime/hyprluggage-shell.pid"
PATH_QS="$T/stubbin:$PATH_STUB"
out=$(HOME="$H" XDG_RUNTIME_DIR="$T/runtime" PATH="$PATH_QS" bash "$IPC" shell ping 2>/dev/null) || true
kill "$fake_pid" 2>/dev/null || true
wait "$fake_pid" 2>/dev/null || true
[[ "$out" == ok ]] && ok "hypr-shell fallback ipc --pid calls stub quickshell" || fail "hypr-shell fallback output '$out'"

cat >"$T/stubbin/quickshell" <<'EOF'
#!/bin/bash
if [[ "${1:-}" == ipc ]]; then
	printf 'Target not found.\n'
	exit 0
fi
exit 0
EOF
chmod +x "$T/stubbin/quickshell"
HYPRLUGGAGE_QS_MODE=resident sleep 30 &
fake_pid=$!
printf '%s\n' "$fake_pid" >"$T/runtime/hyprluggage-shell.pid"
if HOME="$H" XDG_RUNTIME_DIR="$T/runtime" PATH="$PATH_QS" bash "$IPC" shell ping 2>/dev/null; then
	fail "Target not found should exit 1"
else
	ok "hypr-shell maps Target not found to exit 1"
fi
kill "$fake_pid" 2>/dev/null || true
wait "$fake_pid" 2>/dev/null || true

cat >"$T/stubbin/quickshell" <<'EOF'
#!/bin/bash
exit 124
EOF
chmod +x "$T/stubbin/quickshell"
HYPRLUGGAGE_QS_MODE=resident sleep 30 &
fake_pid=$!
printf '%s\n' "$fake_pid" >"$T/runtime/hyprluggage-shell.pid"
if HOME="$H" XDG_RUNTIME_DIR="$T/runtime" PATH="$PATH_QS" bash "$IPC" shell ping 2>/dev/null; then
	fail "timeout stub should not exit 0"
else
	status=$?
	[[ "$status" -eq 3 ]] && ok "hypr-shell maps quickshell timeout to exit 3" || fail "hypr-shell timeout exit $status"
fi
kill "$fake_pid" 2>/dev/null || true
wait "$fake_pid" 2>/dev/null || true

# ── socat socket path ────────────────────────────────────────────────────
if command -v python3 >/dev/null 2>&1; then
	cat >"$T/stubbin/socat" <<'EOF'
#!/bin/bash
printf 'OK\x1fpong\x1e'
exit 0
EOF
	chmod +x "$T/stubbin/socat"
	cat >"$T/stubbin/quickshell" <<'EOF'
#!/bin/bash
echo quickshell-should-not-run >&2
exit 1
EOF
	chmod +x "$T/stubbin/quickshell"
	SOCK="$T/runtime/hyprluggage-shell.sock" python3 -c 'import os,socket; p=os.environ["SOCK"]; os.path.exists(p) and os.unlink(p); s=socket.socket(socket.AF_UNIX); s.bind(p); s.close()'
	HYPRLUGGAGE_QS_MODE=resident sleep 30 &
	fake_pid=$!
	printf '%s\n' "$fake_pid" >"$T/runtime/hyprluggage-shell.pid"
	out=$(HOME="$H" XDG_RUNTIME_DIR="$T/runtime" PATH="$T/stubbin:$PATH_STUB" bash "$IPC" shell ping 2>/dev/null) || true
	[[ "$out" == pong ]] && ok "hypr-shell uses socat socket when available" || fail "socat path output '$out'"
	kill "$fake_pid" 2>/dev/null || true
	wait "$fake_pid" 2>/dev/null || true
fi

# ── hypr-shell-run env and pidfile ───────────────────────────────────────
mkdir -p "$H/.config/quickshell/hyprluggage"
cp "$HOST_QML" "$H/.config/quickshell/hyprluggage/ShellHost.qml"
cat >"$T/stubbin/quickshell" <<'EOF'
#!/bin/bash
exec sleep 120
EOF
chmod +x "$T/stubbin/quickshell"
HOME="$H" XDG_RUNTIME_DIR="$T/runtime" PATH="$T/stubbin:$PATH_STUB" bash "$RUN" &
run_pid=$!
sleep 0.3
if [[ -f "$T/runtime/hyprluggage-shell.pid" ]]; then
	ok "hypr-shell-run writes pidfile"
	saved_pid=$(<"$T/runtime/hyprluggage-shell.pid")
	if [[ -r "/proc/$saved_pid/environ" ]]; then
		env_blob=$(tr '\0' '\n' <"/proc/$saved_pid/environ")
		grep -qx 'HYPRLUGGAGE_QS_MODE=resident' <<<"$env_blob" && ok "hypr-shell-run sets resident mode" || fail "missing HYPRLUGGAGE_QS_MODE=resident"
		grep -q '^MALLOC_CONF=narenas:2' <<<"$env_blob" && ok "hypr-shell-run sets MALLOC_CONF" || fail "missing MALLOC_CONF"
		grep -qx 'QS_DISABLE_FILE_WATCHER=1' <<<"$env_blob" && ok "hypr-shell-run sets QS_DISABLE_FILE_WATCHER" || fail "missing QS_DISABLE_FILE_WATCHER"
		grep -qx 'QS_NO_RELOAD_POPUP=1' <<<"$env_blob" && ok "hypr-shell-run sets QS_NO_RELOAD_POPUP" || fail "missing QS_NO_RELOAD_POPUP"
		grep -qx 'QS_DISABLE_CRASH_HANDLER=1' <<<"$env_blob" && ok "hypr-shell-run sets QS_DISABLE_CRASH_HANDLER" || fail "missing QS_DISABLE_CRASH_HANDLER"
	else
		fail "hypr-shell-run pid not readable"
	fi
else
	fail "hypr-shell-run did not write pidfile"
fi
kill "$run_pid" 2>/dev/null || true
pkill -P "$run_pid" 2>/dev/null || true
wait "$run_pid" 2>/dev/null || true

# ── unit file ────────────────────────────────────────────────────────────
if grep -q 'Restart=on-failure' "$UNIT" && grep -q 'PartOf=graphical-session.target' "$UNIT" && grep -q 'shell.off' "$UNIT"; then
	ok "hyprluggage-shell.service has restart, PartOf, and shell.off condition"
else
	fail "hyprluggage-shell.service missing expected directives"
fi

# ── 70-quickshell hook IPC ───────────────────────────────────────────────
cat >"$H/.local/bin/hypr-shell" <<'EOF'
#!/bin/bash
if [[ "${1:-}" == -q && "${2:-}" == shell && "${3:-}" == applyColors ]]; then
	exit 1
fi
exit 1
EOF
chmod +x "$H/.local/bin/hypr-shell"
mkdir -p "$H/.config/hyprluggage"
ln -sfn "$ROOT/themes/tokyo-night" "$H/.config/hyprluggage/current"
printf 'tokyo-night\n' >"$H/.config/hyprluggage/.current-theme"
if HOME="$H" XDG_STATE_HOME="$H/.local/state" XDG_RUNTIME_DIR="$T/runtime" CURRENT_LINK="$H/.config/hyprluggage/current" bash "$HOOK"; then
	ok "70-quickshell.sh exits 0 when hypr-shell applyColors fails"
else
	fail "70-quickshell.sh should exit 0 when IPC fails"
fi

# ── IpcHandler methods vs socketMethods ──────────────────────────────────
for method in ping active summon toggle hide applyColors reloadColors colors; do
	if grep -q "function $method" "$HOST_QML"; then
		ok "IpcHandler declares $method"
	else
		fail "IpcHandler missing $method"
	fi
done

# ── Phase 1: hypr-qs-theme resident client ─────────────────────────────
cp "$ROOT/.config/hypr/scripts/hyprluggage-dir" "$H/.config/hypr/scripts/hyprluggage-dir"
chmod +x "$H/.config/hypr/scripts/hyprluggage-dir"
printf '%s\n' "$ROOT" >"$H/.local/state/hyprluggage/dir"
printf 'tokyo-night\n' >"$H/.config/hyprluggage/.current-theme"
mkdir -p "$H/.config/quickshell/hyprluggage"
cp "$ROOT/.config/quickshell/hyprluggage/shell.qml" "$H/.config/quickshell/hyprluggage/"
cp "$HOST_QML" "$H/.config/quickshell/hyprluggage/"

qs_calls="$T/qs_calls.log"
ipc_calls="$T/ipc_calls.log"
: >"$qs_calls"
: >"$ipc_calls"

cat >"$H/.local/bin/hypr-shell" <<EOF
#!/bin/bash
printf '%s\n' "\$*" >>"$ipc_calls"
case "\${2:-}" in
active) printf '\n'; exit 0 ;;
summon) printf 'ok\n'; exit 0 ;;
hide) exit 0 ;;
esac
exit 1
EOF
chmod +x "$H/.local/bin/hypr-shell"

cat >"$T/stubbin/quickshell" <<EOF
#!/bin/bash
printf '%s\n' "\$*" >>"$qs_calls"
exec sleep 120
EOF
chmod +x "$T/stubbin/quickshell"
ln -sf "$T/stubbin/quickshell" "$T/bin/quickshell"

rm -f "$ipc_calls" "$qs_calls"
HOME="$H" XDG_STATE_HOME="$H/.local/state" XDG_RUNTIME_DIR="$T/runtime" PATH="$T/stubbin:$PATH_STUB" bash "$QS_THEME" &
theme_pid=$!
sleep 0.5
kill "$theme_pid" 2>/dev/null || true
wait "$theme_pid" 2>/dev/null || true

if grep -q 'shell summon theme' "$ipc_calls" && ! grep -q quickshell "$qs_calls" 2>/dev/null; then
	ok "hypr-qs-theme calls summon theme without starting quickshell"
else
	fail "hypr-qs-theme resident theme path (ipc=$(cat "$ipc_calls" 2>/dev/null); qs=$(cat "$qs_calls" 2>/dev/null))"
fi

cat >"$H/.local/bin/hypr-shell" <<EOF
#!/bin/bash
printf '%s\n' "\$*" >>"$ipc_calls"
case "\${2:-}" in
active) printf 'theme\n'; exit 0 ;;
hide) exit 0 ;;
esac
exit 1
EOF
chmod +x "$H/.local/bin/hypr-shell"
: >"$ipc_calls"
HOME="$H" XDG_STATE_HOME="$H/.local/state" XDG_RUNTIME_DIR="$T/runtime" PATH="$T/stubbin:$PATH_STUB" bash "$QS_THEME" || true
if grep -q 'shell hide' "$ipc_calls"; then
	ok "hypr-qs-theme hides when active panel matches"
else
	fail "hypr-qs-theme did not call hide for active theme"
fi

cat >"$H/.local/bin/hypr-shell" <<'EOF'
#!/bin/bash
exit 1
EOF
chmod +x "$H/.local/bin/hypr-shell"
: >"$qs_calls"
rm -f "$T/runtime/hyprluggage-qs-theme.pid" "$T/runtime/hyprluggage-qs-theme.mode"
HOME="$H" XDG_STATE_HOME="$H/.local/state" XDG_RUNTIME_DIR="$T/runtime" PATH="$T/stubbin:$PATH_STUB" bash "$QS_THEME" &
od_pid=$!
for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
	[[ -f "$T/runtime/hyprluggage-qs-theme.pid" ]] && break
	sleep 0.1
done
if [[ -f "$T/runtime/hyprluggage-qs-theme.pid" ]]; then
	ok "hypr-qs-theme starts on-demand quickshell when IPC fails"
else
	fail "hypr-qs-theme did not start on-demand picker"
fi
if [[ -f "$T/runtime/hyprluggage-qs-theme.pid" ]]; then
	kill "$(<"$T/runtime/hyprluggage-qs-theme.pid")" 2>/dev/null || true
fi
kill "$od_pid" 2>/dev/null || true
wait "$od_pid" 2>/dev/null || true
pkill -f "sleep 120" 2>/dev/null || true

cat >"$H/.local/bin/hypr-shell" <<'EOF'
#!/bin/bash
exit 3
EOF
chmod +x "$H/.local/bin/hypr-shell"
: >"$qs_calls"
if HOME="$H" XDG_STATE_HOME="$H/.local/state" XDG_RUNTIME_DIR="$T/runtime" PATH="$T/stubbin:$PATH_STUB" bash "$QS_THEME"; then
	fail "hypr-qs-theme should exit 1 on IPC exit 3"
else
	status=$?
	[[ "$status" -eq 1 ]] && ok "hypr-qs-theme exits 1 on IPC exit 3" || fail "hypr-qs-theme exit $status on IPC 3"
fi
if [[ ! -f "$T/runtime/hyprluggage-qs-theme.pid" ]]; then
	ok "hypr-qs-theme does not start quickshell on IPC exit 3"
else
	fail "hypr-qs-theme started quickshell on IPC exit 3"
fi

rm -f "$T/runtime/hyprluggage-qs-theme.pid" "$ipc_calls"
cat >"$H/.local/bin/hypr-shell" <<'EOF'
#!/bin/bash
echo "resident-should-not-be-called" >&2
exit 0
EOF
chmod +x "$H/.local/bin/hypr-shell"
HOME="$H" XDG_STATE_HOME="$H/.local/state" XDG_RUNTIME_DIR="$T/runtime" PATH="$T/stubbin:$PATH_STUB" bash "$QS_THEME" --on-demand --no-fallback &
od_pid=$!
for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
	[[ -f "$T/runtime/hyprluggage-qs-theme.pid" ]] && break
	sleep 0.1
done
if [[ -f "$T/runtime/hyprluggage-qs-theme.pid" ]] && ! grep -q 'shell active' "$ipc_calls" 2>/dev/null; then
	ok "hypr-qs-theme --on-demand skips resident IPC"
else
	fail "hypr-qs-theme --on-demand did not start on-demand picker or called resident"
fi
if [[ -f "$T/runtime/hyprluggage-qs-theme.pid" ]]; then
	kill "$(<"$T/runtime/hyprluggage-qs-theme.pid")" 2>/dev/null || true
fi
kill "$od_pid" 2>/dev/null || true
wait "$od_pid" 2>/dev/null || true
pkill -f "sleep 120" 2>/dev/null || true

if ! grep -rq 'Qt\.quit' "$ROOT/.config/quickshell/hyprluggage/ThemeSwitcher.qml" "$ROOT/.config/quickshell/hyprluggage/WallpaperPicker.qml"; then
	ok "Qt.quit() only outside pickers"
else
	fail "pickers still call Qt.quit()"
fi
if grep -q 'Qt\.quit' "$SHELL_QML"; then
	ok "shell.qml retains on-demand Qt.quit()"
else
	fail "shell.qml missing on-demand Qt.quit()"
fi

if grep -q 'Wants=hyprluggage-shell.service' "$TARGET"; then
	ok "hyprluggage-session.target wants hyprluggage-shell"
else
	fail "session target missing Wants=hyprluggage-shell.service"
fi

if ((fails)); then
	echo "$fails failed"
	exit 1
fi
echo "all checks passed"
exit 0
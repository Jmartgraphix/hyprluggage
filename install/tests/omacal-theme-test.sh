#!/bin/bash
# Test for install/themes/hooks/60-omacal.sh. Fake HOME under /tmp, no Hyprland,
# no OmaCal. Every real theme plus a few synthetic ones.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
HOOK="$ROOT/install/themes/hooks/60-omacal.sh"
THEMES="${THEMES_DIR:-$ROOT/themes}"

T="$(mktemp -d /tmp/omacal-theme-test-XXXXXX)"
trap 'rm -rf "$T"' EXIT
H="$T/home"
LINK="$H/.local/state/omarchy/current/theme"
STORE="$H/.local/state/hyprluggage/omacal-theme"
fails=0
fail() { echo "FAIL: $*" >&2; fails=$((fails + 1)); }
ok() { echo "OK: $*"; }

reset_home() {
	rm -rf "$H"
	mkdir -p "$H/.config/hyprluggage"
}
use_root() { # $1 = theme root dir, $2 = name
	ln -sfn "$1" "$H/.config/hyprluggage/current"
	echo "$2" >"$H/.config/hyprluggage/.current-theme"
}
use_theme() {
	local root="$THEMES/$1"
	[[ "$1" == dynamic ]] && root="$root/baseline"
	use_root "$root" "$1"
}
run() { # isolated from a real OmaCal process on the machine running the test
	HOME="$H" OMACAL_FORCE=1 OMACAL_PIDS="" CURRENT_LINK="$H/.config/hyprluggage/current" bash "$HOOK"
}
val() { sed -n "s/^$1 = \"\(.*\)\"\$/\1/p" "$STORE/colors.toml"; }
nothing_created() { [[ ! -e "$H/.local/state/omarchy" && ! -e "$STORE" ]]; }

# 1. every theme: exit 0, link -> store, four well-formed values, no leftovers
reset_home
n=0
for d in "$THEMES"/*/; do
	name="$(basename "$d")"
	[[ -f "$d/theme.toml" ]] || continue
	use_theme "$name"
	run || fail "$name: hook exit $?"
	[[ -L "$LINK" && "$(readlink "$LINK")" == "$STORE" ]] || fail "$name: theme link is wrong"
	for k in background foreground accent; do
		[[ "$(val $k)" =~ ^#[0-9a-f]{6}$ ]] || fail "$name: $k='$(val $k)'"
	done
	[[ "$(val mode)" == dark ]] || fail "$name: mode='$(val mode)' (all shipped themes are dark)"
	n=$((n + 1))
done
((n >= 12)) || fail "only $n themes checked"
leftovers="$(find "$H/.local/state" -name '.*.*' | head -3)"
[[ -z "$leftovers" ]] || fail "temp files left: $leftovers"
[[ ! -e "$H/.config/omarchy" ]] || fail "created ~/.config/omarchy"
ok "$n themes"

# 2. known values (also proves static and dynamic read the same files)
use_theme gruvbox && run
[[ "$(val background)/$(val foreground)/$(val accent)" == "#111313/#ddc7a1/#89b482" ]] || fail "gruvbox values: $(grep -v '^#' "$STORE/colors.toml" | tr '\n' ' ')"
use_theme tokyo-night && run
[[ "$(val background)/$(val foreground)/$(val accent)" == "#1a1b26/#c0caf5/#7dcfff" ]] || fail "tokyo-night values"
use_theme dynamic && run
[[ "$(val background)/$(val foreground)/$(val accent)" == "#0e1416/#dee3e5/#82d3e2" ]] || fail "dynamic baseline values"
ok "known values"

# 3. the entry is replaced on change (OmaCal watches the parent dir) and left alone when unchanged
use_theme gruvbox && run
i1="$(stat -c %i "$LINK")"
run
[[ "$(stat -c %i "$LINK")" == "$i1" ]] || fail "unchanged colors replaced the link"
use_theme nordic && run
[[ "$(stat -c %i "$LINK")" != "$i1" ]] || fail "changed colors did not replace the link"
ok "link replaced only on change"

# 4. synthetic themes: light mode, missing accent sources, missing alacritty
mk_theme() { # $1 = dir, $2 = background, $3 = with rofi/hypr (1/0)
	mkdir -p "$1/.config/alacritty" "$1/.config/rofi" "$1/.config/hypr/theme"
	printf "[colors.primary]\nbackground = '%s'\nforeground = \"#101010\"\n" "$2" >"$1/.config/alacritty/colors.toml"
	if (($3)); then
		printf '* {\n    primary: #336699;\n    primary-container: #ff0000;\n}\n' >"$1/.config/rofi/colors.rasi"
	else
		rm -rf "$1/.config/rofi"
	fi
	rm -rf "$1/.config/hypr"
}
reset_home
mk_theme "$T/light" "#fafafa" 1
use_root "$T/light" light && run
[[ "$(val mode)" == light && "$(val accent)" == "#336699" ]] || fail "light theme: mode='$(val mode)' accent='$(val accent)'"
mk_theme "$T/noaccent" "#202020" 0
use_root "$T/noaccent" noaccent && run
grep -q '^accent' "$STORE/colors.toml" && fail "accent written with no source"
[[ "$(val mode)" == dark ]] || fail "noaccent: mode"
# hypr active_border is the fallback accent source
mkdir -p "$T/noaccent/.config/hypr/theme"
printf 'return {\n  active_border = "rgba(CBA6F7aa)",\n}\n' >"$T/noaccent/.config/hypr/theme/colors.lua"
run
[[ "$(val accent)" == "#cba6f7" ]] || fail "active_border fallback: '$(val accent)'"
reset_home
mkdir -p "$T/nothing"
use_root "$T/nothing" nothing && run
nothing_created || fail "no alacritty colors: something was created"
ok "synthetic themes"

# 5. guards, including arm-before-launch (no binary, no data dir)
reset_home
use_theme gruvbox
touch "$H/.config/hyprluggage/omacal.off"
HOME="$H" OMACAL_NO_SYSTEM=1 OMACAL_PIDS="" CURRENT_LINK="$H/.config/hyprluggage/current" PATH="/usr/bin:/bin" bash "$HOOK"
nothing_created || fail "omacal.off ignored"
rm "$H/.config/hyprluggage/omacal.off"
HOME="$H" OMACAL_NO_SYSTEM=1 OMACAL_PIDS="" CURRENT_LINK="$H/.config/hyprluggage/current" PATH="/usr/bin:/bin" bash "$HOOK"
[[ -L "$LINK" && "$(readlink "$LINK")" == "$STORE" ]] || fail "arm: theme link is wrong"
[[ -f "$STORE/colors.toml" && -f "$STORE/watcher-primed" ]] || fail "arm: colors or marker missing"
[[ "$(val background)" == "#111313" ]] || fail "arm: background='$(val background)'"
[[ ! -e "$H/.config/omarchy" ]] || fail "arm: created ~/.config/omarchy"
ok "arm before launch"
rm -rf "$H/.local/state"
mkdir -p "$H/.config/omarchy"
HOME="$H" OMACAL_NO_SYSTEM=1 OMACAL_PIDS="" CURRENT_LINK="$H/.config/hyprluggage/current" PATH="/usr/bin:/bin" bash "$HOOK"
nothing_created || fail "config dir omarchy exists: hook wrote state"
rmdir "$H/.config/omarchy"
mkdir -p "$LINK"
echo mine >"$LINK/colors.toml"
run
[[ ! -L "$LINK" && "$(cat "$LINK/colors.toml")" == mine ]] || fail "foreign theme dir was replaced"
rm -rf "$LINK"
ln -s "$T" "$LINK"
run
[[ "$(readlink "$LINK")" == "$T" ]] || fail "foreign theme symlink was replaced"
ok "guards"

# 6. restart once, and never without a Wayland session
reset_home
use_theme gruvbox
log="$T/launch.log"
: >"$log"
cat >"$T/fake-omacal" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >> "$OMACAL_TEST_LOG"
if [[ "${1:-}" == "--quit" && -n "${OMACAL_TEST_PID:-}" ]]; then
	kill "$OMACAL_TEST_PID" 2>/dev/null || true
fi
exit 0
EOF
chmod +x "$T/fake-omacal"
sleep 30 &
spid=$!
HOME="$H" OMACAL_NO_SYSTEM=1 OMACAL_PIDS="$spid" OMACAL_LAUNCHER="$T/fake-omacal" \
	OMACAL_TEST_LOG="$log" OMACAL_TEST_PID="$spid" WAYLAND_DISPLAY=wayland-test \
	CURRENT_LINK="$H/.config/hyprluggage/current" PATH="/usr/bin:/bin" bash "$HOOK"
sleep 0.3
[[ -f "$STORE/watcher-primed" ]] || fail "restart: marker missing"
[[ "$(grep -c -- '--quit' "$log")" == 1 ]] || fail "restart: quit count $(grep -c -- '--quit' "$log" || true) log=$(cat "$log")"
[[ "$(wc -l <"$log")" -ge 2 ]] || fail "restart: no relaunch ($(cat "$log"))"
# path is present now: a second run must not quit or relaunch
lines=$(wc -l <"$log")
HOME="$H" OMACAL_NO_SYSTEM=1 OMACAL_PIDS="" OMACAL_LAUNCHER="$T/fake-omacal" \
	OMACAL_TEST_LOG="$log" WAYLAND_DISPLAY=wayland-test \
	CURRENT_LINK="$H/.config/hyprluggage/current" PATH="/usr/bin:/bin" bash "$HOOK"
[[ "$(wc -l <"$log")" == "$lines" ]] || fail "restart: second run invoked the launcher"
# marker kept, link removed, process not running: no relaunch
rm -f "$LINK"
HOME="$H" OMACAL_NO_SYSTEM=1 OMACAL_PIDS="" OMACAL_LAUNCHER="$T/fake-omacal" \
	OMACAL_TEST_LOG="$log" WAYLAND_DISPLAY=wayland-test \
	CURRENT_LINK="$H/.config/hyprluggage/current" PATH="/usr/bin:/bin" bash "$HOOK"
[[ "$(wc -l <"$log")" == "$lines" ]] || fail "restart: marker did not suppress relaunch"
ok "restart once"
# no Wayland session: write the path, do not quit
reset_home
use_theme tokyo-night
: >"$log"
sleep 30 &
spid=$!
env -u WAYLAND_DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE \
	HOME="$H" OMACAL_NO_SYSTEM=1 OMACAL_PIDS="$spid" OMACAL_LAUNCHER="$T/fake-omacal" \
	OMACAL_TEST_LOG="$log" OMACAL_TEST_PID="$spid" \
	CURRENT_LINK="$H/.config/hyprluggage/current" PATH="/usr/bin:/bin" bash "$HOOK"
[[ -f "$STORE/watcher-primed" && -f "$STORE/colors.toml" ]] || fail "no-wayland: files missing"
[[ ! -s "$log" ]] || fail "no-wayland: launcher was called ($(cat "$log"))"
kill "$spid" 2>/dev/null || true
wait "$spid" 2>/dev/null || true
ok "no restart without wayland"

if ((fails > 0)); then
	echo "omacal theme test: $fails failure(s)" >&2
	exit 1
fi
echo "omacal theme test: all good"

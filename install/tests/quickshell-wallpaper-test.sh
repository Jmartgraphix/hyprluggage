#!/bin/bash
# Wallpaper manifest, lock, fallback, and --apply checks for hypr-qs-theme.
# Fake HOME under /tmp. No Quickshell UI, no real awww or matugen.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LAUNCHER="$ROOT/.local/bin/hypr-qs-theme"
SELECT="$ROOT/.config/rofi/scripts/selectWall"
WALLPICKER="$ROOT/.config/rofi/scripts/wallPicker"

T="$(mktemp -d /tmp/quickshell-wallpaper-test-XXXXXX)"
trap 'rm -rf "$T"' EXIT
H="$T/home"
fails=0
fail() { echo "FAIL: $*" >&2; fails=$((fails + 1)); }
ok() { echo "OK: $*"; }

mkdir -p "$H/.config/hypr/scripts" "$H/.config/hyprluggage" "$H/.config/rofi/scripts" \
	"$H/.local/bin" "$H/.local/state/hyprluggage" "$H/Wallpapers/sub" "$T/bin" "$T/runtime" \
	"$T/repo/install/themes" "$T/repo/themes/dynamic"
cp "$ROOT/.config/hypr/scripts/wallpaper-lib.sh" "$H/.config/hypr/scripts/wallpaper-lib.sh"
cp "$ROOT/.config/hypr/scripts/hyprluggage-dir" "$H/.config/hypr/scripts/hyprluggage-dir"
cp "$ROOT/.config/rofi/scripts/thumbcache" "$H/.config/rofi/scripts/thumbcache"
chmod +x "$H/.config/hypr/scripts/hyprluggage-dir" "$H/.config/rofi/scripts/thumbcache"
printf '%s\n' "$T/repo" >"$H/.local/state/hyprluggage/dir"
printf '%s\n' "dynamic" >"$H/.config/hyprluggage/.current-theme"
printf 'img\n' >"$H/Wallpapers/plain.jpg"
printf 'img\n' >"$H/Wallpapers/sub/plain.jpg"
printf 'img\n' >"$H/Wallpapers/with space.png"

cat >"$T/repo/install/themes/hyprluggage" <<'EOF'
#!/bin/bash
printf 'reload\n' >>"${HYPRLUGGAGE_TEST_LOG:?}"
EOF
chmod +x "$T/repo/install/themes/hyprluggage"

for f in /usr/bin/* /bin/*; do
	base=$(basename "$f")
	[[ "$base" == quickshell || "$base" == awww || "$base" == matugen || "$base" == notify-send || "$base" == pgrep || "$base" == makoctl ]] && continue
	[[ -e "$T/bin/$base" ]] && continue
	ln -s "$f" "$T/bin/$base" 2>/dev/null || true
done

cat >"$T/bin/notify-send" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >>"${NOTIFY_LOG:?}"
EOF
cat >"$T/bin/awww" <<'EOF'
#!/bin/bash
if [[ "${1:-}" == "query" ]]; then
	printf 'currently displaying: image: %s\n' "${AWWW_CURRENT:-}"
	exit 0
fi
printf 'awww %s\n' "$*" >>"${APPLY_LOG:?}"
EOF
cat >"$T/bin/matugen" <<'EOF'
#!/bin/bash
printf 'matugen %s\n' "$*" >>"${APPLY_LOG:?}"
EOF
cat >"$T/bin/pgrep" <<'EOF'
#!/bin/bash
exit 1
EOF
chmod +x "$T/bin/notify-send" "$T/bin/awww" "$T/bin/matugen" "$T/bin/pgrep"
NO_QS_PATH="$T/bin"

export HOME="$H" XDG_STATE_HOME="$H/.local/state" XDG_RUNTIME_DIR="$T/runtime" XDG_CACHE_HOME="$H/.cache"
export NOTIFY_LOG="$T/notify.log" APPLY_LOG="$T/apply.log" HYPRLUGGAGE_TEST_LOG="$T/reload.log" AWWW_CURRENT="$H/Wallpapers/plain.jpg"
: >"$NOTIFY_LOG"
: >"$APPLY_LOG"
: >"$HYPRLUGGAGE_TEST_LOG"

if ! manifest=$(PATH="$NO_QS_PATH" bash "$LAUNCHER" --dynamic --print-wallpapers); then
	fail "--print-wallpapers exited non-zero"
	echo "$fails failed"
	exit 1
fi
if printf '%s\n' "$manifest" | jq -e '.wallpapers | length == 3' >/dev/null; then
	ok "wallpaper manifest lists recursive files"
else
	fail "wallpaper manifest count is wrong"
fi
labels=$(printf '%s\n' "$manifest" | jq -r '.wallpapers[].label' | LC_ALL=C sort)
expected=$(printf '%s\n' "plain.jpg" "sub/plain.jpg" "with space.png" | LC_ALL=C sort)
if [[ "$labels" == "$expected" ]]; then
	ok "wallpaper labels are relative and keep duplicate basenames"
else
	fail "wallpaper labels were: $labels"
fi
if printf '%s\n' "$manifest" | jq -e --arg p "$H/Wallpapers/plain.jpg" '.current == $p and .mode == "dynamic"' >/dev/null; then
	ok "wallpaper manifest records mode and current image"
else
	fail "wallpaper manifest mode/current mismatch"
fi

if HOME="$H" XDG_STATE_HOME="$H/.local/state" PATH="$NO_QS_PATH" bash -c 'printf "%s\n" "$1" >"$HOME/.local/state/hyprluggage/dir"' _ "$ROOT" &&
	PATH="$NO_QS_PATH" bash "$LAUNCHER" --print-manifest | jq -e '.themes | length > 0' >/dev/null; then
	ok "theme manifest still prints"
else
	fail "theme manifest regression"
fi
printf '%s\n' "$T/repo" >"$H/.local/state/hyprluggage/dir"

printf '%s\n' "kanagawa" >"$H/.config/hyprluggage/.current-theme"
: >"$NOTIFY_LOG"
if PATH="$NO_QS_PATH" bash "$LAUNCHER" --dynamic --no-fallback; then
	ok "--dynamic on a static theme exits 0"
else
	fail "--dynamic on a static theme exited non-zero"
fi
if grep -q "Theme Locked" "$NOTIFY_LOG"; then
	ok "--dynamic on a static theme notifies Theme Locked"
else
	fail "--dynamic on a static theme did not notify Theme Locked"
fi

printf '%s\n' "dynamic" >"$H/.config/hyprluggage/.current-theme"
mv "$H/Wallpapers" "$H/Wallpapers.bak"
mkdir -p "$H/Wallpapers"
: >"$NOTIFY_LOG"
if PATH="$NO_QS_PATH" bash "$LAUNCHER" --wallpaper --no-fallback; then
	fail "empty Wallpapers exited 0"
else
	status=$?
	[[ "$status" -eq 1 ]] && ok "empty Wallpapers exits 1" || fail "empty Wallpapers exit $status"
fi
sleep 0.2
if grep -q "No Wallpapers Found" "$NOTIFY_LOG"; then
	ok "empty Wallpapers notifies"
else
	fail "empty Wallpapers did not notify"
fi
rm -rf "$H/Wallpapers"
mv "$H/Wallpapers.bak" "$H/Wallpapers"

marker="$T/picker.marker"
cat >"$H/.config/rofi/scripts/selectWall" <<EOF
#!/bin/bash
printf 'dynamic\n' >"$marker"
EOF
cat >"$H/.config/rofi/scripts/wallPicker" <<EOF
#!/bin/bash
printf 'wallpaper\n' >"$marker"
EOF
chmod +x "$H/.config/rofi/scripts/selectWall" "$H/.config/rofi/scripts/wallPicker"

rm -f "$marker"
PATH="$NO_QS_PATH" bash "$LAUNCHER" --dynamic || true
if [[ -f "$marker" ]] && grep -qx dynamic "$marker"; then
	ok "--dynamic falls back to selectWall"
else
	fail "--dynamic did not fall back to selectWall"
fi

rm -f "$marker"
PATH="$NO_QS_PATH" bash "$LAUNCHER" --wallpaper || true
if [[ -f "$marker" ]] && grep -qx wallpaper "$marker"; then
	ok "--wallpaper falls back to wallPicker"
else
	fail "--wallpaper did not fall back to wallPicker"
fi

rm -f "$marker"
if PATH="$NO_QS_PATH" bash "$LAUNCHER" --dynamic --no-fallback; then
	fail "--dynamic --no-fallback exited 0 without quickshell"
else
	status=$?
	[[ "$status" -eq 1 ]] && ok "--dynamic --no-fallback exits 1" || fail "--dynamic --no-fallback exit $status"
fi
if [[ -f "$marker" ]]; then
	fail "--no-fallback ran a rofi picker"
else
	ok "--no-fallback did not run a rofi picker"
fi

# Restore the real picker scripts for --apply checks.
: >"$APPLY_LOG"
: >"$NOTIFY_LOG"
: >"$HYPRLUGGAGE_TEST_LOG"
if PATH="$NO_QS_PATH" bash "$SELECT" --apply "$H/Wallpapers/with space.png"; then
	ok "selectWall --apply exited 0"
else
	fail "selectWall --apply exited non-zero"
fi
if grep -q -- "--transition-type grow" "$APPLY_LOG" && grep -q -- "--transition-pos top-right" "$APPLY_LOG"; then
	ok "selectWall --apply uses the grow/top-right transition"
else
	fail "selectWall --apply transition args: $(cat "$APPLY_LOG")"
fi
if grep -q "Colors from wallpaper" "$NOTIFY_LOG"; then
	ok "selectWall --apply notifies Dynamic"
else
	fail "selectWall --apply did not notify Dynamic"
fi

: >"$APPLY_LOG"
: >"$NOTIFY_LOG"
if PATH="$NO_QS_PATH" bash "$WALLPICKER" --apply "$H/Wallpapers/sub/plain.jpg"; then
	ok "wallPicker --apply exited 0"
else
	fail "wallPicker --apply exited non-zero"
fi
if grep -q -- "--transition-type center" "$APPLY_LOG" && grep -q -- "--transition-pos bottom" "$APPLY_LOG"; then
	ok "wallPicker --apply uses the center/bottom transition"
else
	fail "wallPicker --apply transition args: $(cat "$APPLY_LOG")"
fi
if grep -q "Wallpaper" "$NOTIFY_LOG"; then
	ok "wallPicker --apply notifies Wallpaper"
else
	fail "wallPicker --apply did not notify Wallpaper"
fi

if ((fails)); then
	echo "$fails failed"
	exit 1
fi
echo "all checks passed"
exit 0

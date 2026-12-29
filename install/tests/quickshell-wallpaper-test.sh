#!/bin/bash
# Wallpaper manifest, fallback, apply, and random-wallpaper checks for hypr-qs-theme.
# Fake HOME under /tmp. No Quickshell UI, no real awww or matugen.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LAUNCHER="$ROOT/.local/bin/hypr-qs-theme"
SELECT="$ROOT/.config/rofi/scripts/selectWall"
WALLPICKER="$ROOT/.config/rofi/scripts/wallPicker"
CYCLE="$ROOT/.config/hypr/scripts/cycle-wallpaper"
APPLY="$ROOT/.local/bin/hypr-qs-wallpaper-apply"
CHANGE="$ROOT/.config/hypr/scripts/change-theme"

T="$(mktemp -d /tmp/quickshell-wallpaper-test-XXXXXX)"
trap 'rm -rf "$T"' EXIT
H="$T/home"
fails=0
fail() { echo "FAIL: $*" >&2; fails=$((fails + 1)); }
ok() { echo "OK: $*"; }

mkdir -p "$H/.config/hypr/scripts" "$H/.config/hyprluggage" "$H/.config/rofi/scripts" \
	"$H/.local/bin" "$H/.local/state/hyprluggage" "$H/Wallpapers/sub" "$T/bin" "$T/runtime" \
	"$T/repo/install/themes" "$T/repo/themes/dynamic" "$T/repo/themes/kanagawa/backgrounds"
cp "$ROOT/.config/hypr/scripts/wallpaper-lib.sh" "$H/.config/hypr/scripts/wallpaper-lib.sh"
cp "$ROOT/.config/hypr/scripts/hyprluggage-dir" "$H/.config/hypr/scripts/hyprluggage-dir"
cp "$ROOT/.config/hypr/scripts/cycle-wallpaper" "$H/.config/hypr/scripts/cycle-wallpaper"
cp "$ROOT/.config/rofi/scripts/thumbcache" "$H/.config/rofi/scripts/thumbcache"
cp "$ROOT/.config/rofi/scripts/wallPicker" "$H/.config/rofi/scripts/wallPicker"
chmod +x "$H/.config/hypr/scripts/hyprluggage-dir" "$H/.config/hypr/scripts/cycle-wallpaper" \
	"$H/.config/rofi/scripts/thumbcache" "$H/.config/rofi/scripts/wallPicker"
printf '%s\n' "$T/repo" >"$H/.local/state/hyprluggage/dir"
printf '%s\n' "dynamic" >"$H/.config/hyprluggage/.current-theme"
printf 'img\n' >"$H/Wallpapers/plain.jpg"
printf 'img\n' >"$H/Wallpapers/sub/plain.jpg"
printf 'img\n' >"$H/Wallpapers/with space.png"
printf 'img\n' >"$T/repo/themes/kanagawa/backgrounds/theme-a.jpg"
printf 'img\n' >"$T/repo/themes/kanagawa/backgrounds/theme-b.png"

cat >"$T/repo/install/themes/hyprluggage" <<'EOF'
#!/bin/bash
printf 'reload\n' >>"${HYPRLUGGAGE_TEST_LOG:?}"
EOF
chmod +x "$T/repo/install/themes/hyprluggage"

for f in /usr/bin/* /bin/*; do
	base=$(basename "$f")
	[[ "$base" == quickshell || "$base" == awww || "$base" == matugen || "$base" == notify-send || "$base" == pgrep || "$base" == makoctl || "$base" == hyprctl ]] && continue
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
cat >"$T/bin/hyprctl" <<'EOF'
#!/bin/bash
printf '[{"width":1920}]\n'
EOF
chmod +x "$T/bin/notify-send" "$T/bin/awww" "$T/bin/matugen" "$T/bin/pgrep" "$T/bin/hyprctl"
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
if printf '%s\n' "$manifest" | jq -e --arg p "$H/Wallpapers/plain.jpg" '.current == $p and .mode == "wallpaper" and .effect == "recolor"' >/dev/null; then
	ok "dynamic wallpaper manifest records mode, current image, and recolor effect"
else
	fail "dynamic wallpaper manifest mode/current/effect mismatch"
fi
if printf '%s\n' "$manifest" | jq -e '[.wallpapers[].source] | unique == ["wallpapers"]' >/dev/null; then
	ok "dynamic manifest lists only ~/Wallpapers"
else
	fail "dynamic manifest sources were: $(printf '%s\n' "$manifest" | jq -c '[.wallpapers[].source]')"
fi

if HOME="$H" XDG_STATE_HOME="$H/.local/state" PATH="$NO_QS_PATH" bash -c 'printf "%s\n" "$1" >"$HOME/.local/state/hyprluggage/dir"' _ "$ROOT" &&
	PATH="$NO_QS_PATH" bash "$LAUNCHER" --print-manifest | jq -e '.themes | length > 0' >/dev/null; then
	ok "theme manifest still prints"
else
	fail "theme manifest regression"
fi
printf '%s\n' "$T/repo" >"$H/.local/state/hyprluggage/dir"

printf '%s\n' "kanagawa" >"$H/.config/hyprluggage/.current-theme"
if static_manifest=$(PATH="$NO_QS_PATH" bash "$LAUNCHER" --wallpaper --print-wallpapers); then
	ok "static wallpaper manifest prints"
else
	fail "static wallpaper manifest exited non-zero"
fi
if printf '%s\n' "$static_manifest" | jq -e '.effect == "wallpaper" and .wallpapers[0].source == "theme" and .wallpapers[0].label == "theme-a.jpg" and .wallpapers[1].source == "theme" and .wallpapers[2].source == "wallpapers"' >/dev/null; then
	ok "static manifest lists theme backgrounds first, then ~/Wallpapers"
else
	fail "static manifest order/source mismatch: $(printf '%s\n' "$static_manifest" | jq -c '[.wallpapers[] | {label,source}]')"
fi

: >"$NOTIFY_LOG"
if PATH="$NO_QS_PATH" bash "$LAUNCHER" --dynamic --no-fallback; then
	fail "--dynamic on a static theme exited 0 without quickshell"
else
	status=$?
	[[ "$status" -eq 1 ]] && ok "--dynamic on a static theme behaves like --wallpaper" || fail "--dynamic on a static theme exit $status"
fi
if grep -q "Theme Locked" "$NOTIFY_LOG"; then
	fail "--dynamic on a static theme notified Theme Locked"
else
	ok "--dynamic on a static theme does not notify Theme Locked"
fi

mv "$H/Wallpapers" "$H/Wallpapers.bak"
mkdir -p "$H/Wallpapers"
if empty_static=$(PATH="$NO_QS_PATH" bash "$LAUNCHER" --wallpaper --print-wallpapers) &&
	printf '%s\n' "$empty_static" | jq -e '.wallpapers | length == 2' >/dev/null; then
	ok "static theme with empty ~/Wallpapers still builds a theme-background manifest"
else
	fail "static empty ~/Wallpapers manifest failed"
fi
marker="$T/picker.marker"
cat >"$H/.config/rofi/scripts/wallPicker" <<EOF
#!/bin/bash
printf 'wallpaper\n' >"$marker"
EOF
chmod +x "$H/.config/rofi/scripts/wallPicker"
rm -f "$marker"
: >"$NOTIFY_LOG"
PATH="$NO_QS_PATH" bash "$LAUNCHER" --wallpaper || true
if [[ -f "$marker" ]] && ! grep -q "No Wallpapers Found" "$NOTIFY_LOG"; then
	ok "static theme with empty ~/Wallpapers still opens the picker"
else
	fail "static theme with empty ~/Wallpapers did not open"
fi
rm -rf "$H/Wallpapers"
mv "$H/Wallpapers.bak" "$H/Wallpapers"
cp "$ROOT/.config/rofi/scripts/wallPicker" "$H/.config/rofi/scripts/wallPicker"
chmod +x "$H/.config/rofi/scripts/wallPicker"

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
if [[ -f "$marker" ]] && grep -qx wallpaper "$marker"; then
	ok "--dynamic falls back to wallPicker"
else
	fail "--dynamic did not fall back to wallPicker"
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
cp "$ROOT/.config/rofi/scripts/wallPicker" "$H/.config/rofi/scripts/wallPicker"
chmod +x "$H/.config/rofi/scripts/wallPicker"
printf '%s\n' "dynamic" >"$H/.config/hyprluggage/.current-theme"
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
if grep -q "Colors from wallpaper" "$NOTIFY_LOG"; then
	ok "wallPicker --apply notifies Dynamic on the dynamic theme"
else
	fail "wallPicker --apply did not notify Dynamic"
fi

printf '%s\n' "kanagawa" >"$H/.config/hyprluggage/.current-theme"
: >"$APPLY_LOG"
: >"$NOTIFY_LOG"
theme_bg="$T/repo/themes/kanagawa/backgrounds/theme-a.jpg"
if PATH="$NO_QS_PATH" bash "$CYCLE" --apply "$theme_bg"; then
	ok "cycle-wallpaper --apply exited 0"
else
	fail "cycle-wallpaper --apply exited non-zero"
fi
if [[ "$(readlink "$T/repo/themes/kanagawa/wallpaper")" == "backgrounds/theme-a.jpg" ]]; then
	ok "cycle-wallpaper --apply updates the theme wallpaper link"
else
	fail "cycle-wallpaper --apply wallpaper link is $(readlink "$T/repo/themes/kanagawa/wallpaper" 2>/dev/null || true)"
fi
if [[ "$(readlink "$H/.config/hyprluggage/wallpaper")" == "$theme_bg" ]]; then
	ok "cycle-wallpaper --apply updates the hyprlock link"
else
	fail "cycle-wallpaper --apply hyprlock link is $(readlink "$H/.config/hyprluggage/wallpaper" 2>/dev/null || true)"
fi

: >"$NOTIFY_LOG"
if PATH="$NO_QS_PATH" bash "$CYCLE" --apply "$H/Wallpapers/plain.jpg"; then
	fail "cycle-wallpaper --apply accepted a path outside theme backgrounds"
else
	ok "cycle-wallpaper --apply rejects a path outside theme backgrounds"
fi
if grep -q "Wallpaper not found" "$NOTIFY_LOG"; then
	ok "cycle-wallpaper --apply notifies Wallpaper not found"
else
	fail "cycle-wallpaper --apply did not notify Wallpaper not found"
fi

printf '%s\n' "dynamic" >"$H/.config/hyprluggage/.current-theme"
: >"$NOTIFY_LOG"
if PATH="$NO_QS_PATH" bash "$CYCLE" --apply "$theme_bg"; then
	ok "cycle-wallpaper --apply refuses on dynamic"
else
	fail "cycle-wallpaper --apply on dynamic exited non-zero"
fi
if grep -q "SUPER+ALT+SPACE" "$NOTIFY_LOG"; then
	ok "cycle-wallpaper on dynamic points to SUPER+ALT+SPACE"
else
	fail "cycle-wallpaper on dynamic notification: $(cat "$NOTIFY_LOG")"
fi

cat >"$H/.config/hypr/scripts/cycle-wallpaper" <<EOF
#!/bin/bash
printf 'theme %s\n' "\$2" >"$marker"
EOF
cat >"$H/.config/rofi/scripts/wallPicker" <<EOF
#!/bin/bash
printf 'wallpapers %s\n' "\$2" >"$marker"
EOF
chmod +x "$H/.config/hypr/scripts/cycle-wallpaper" "$H/.config/rofi/scripts/wallPicker"

rm -f "$marker"
PATH="$NO_QS_PATH" bash "$APPLY" theme "$theme_bg"
if [[ -f "$marker" ]] && grep -qx "theme $theme_bg" "$marker"; then
	ok "hypr-qs-wallpaper-apply theme reaches cycle-wallpaper --apply"
else
	fail "hypr-qs-wallpaper-apply theme did not reach cycle-wallpaper"
fi

rm -f "$marker"
PATH="$NO_QS_PATH" bash "$APPLY" wallpapers "$H/Wallpapers/plain.jpg"
if [[ -f "$marker" ]] && grep -qx "wallpapers $H/Wallpapers/plain.jpg" "$marker"; then
	ok "hypr-qs-wallpaper-apply wallpapers reaches wallPicker --apply"
else
	fail "hypr-qs-wallpaper-apply wallpapers did not reach wallPicker"
fi

rm -f "$marker"
PATH="$NO_QS_PATH" bash "$APPLY" wallpaper "$H/Wallpapers/plain.jpg"
if [[ -f "$marker" ]] && grep -qx "wallpapers $H/Wallpapers/plain.jpg" "$marker"; then
	ok "hypr-qs-wallpaper-apply wallpaper alias reaches wallPicker --apply"
else
	fail "hypr-qs-wallpaper-apply wallpaper alias failed"
fi

cp "$ROOT/.config/hypr/scripts/cycle-wallpaper" "$H/.config/hypr/scripts/cycle-wallpaper"
cp "$ROOT/.config/rofi/scripts/wallPicker" "$H/.config/rofi/scripts/wallPicker"
chmod +x "$H/.config/hypr/scripts/cycle-wallpaper" "$H/.config/rofi/scripts/wallPicker"

printf '%s\n' "kanagawa" >"$H/.config/hyprluggage/.current-theme"
: >"$NOTIFY_LOG"
: >"$APPLY_LOG"
if PATH="$NO_QS_PATH" bash "$CHANGE"; then
	ok "change-theme on a static theme exits 0"
else
	fail "change-theme on a static theme exited non-zero"
fi
if grep -q "Theme Locked" "$NOTIFY_LOG"; then
	fail "change-theme on a static theme notified Theme Locked"
else
	ok "change-theme on a static theme does not notify Theme Locked"
fi
if grep -q '^awww ' "$APPLY_LOG"; then
	ok "change-theme on a static theme applies a wallpaper"
else
	fail "change-theme on a static theme did not apply a wallpaper"
fi

mv "$H/Wallpapers" "$H/Wallpapers.bak"
mkdir -p "$H/Wallpapers"
: >"$NOTIFY_LOG"
: >"$APPLY_LOG"
rm -f "$T/repo/themes/kanagawa/wallpaper"
if PATH="$NO_QS_PATH" bash "$CHANGE"; then
	ok "change-theme on static with only theme backgrounds exits 0"
else
	fail "change-theme on static with only theme backgrounds exited non-zero"
fi
if [[ "$(readlink "$T/repo/themes/kanagawa/wallpaper" 2>/dev/null || true)" == backgrounds/* ]]; then
	ok "change-theme on static can pick a theme background"
else
	fail "change-theme on static did not apply a theme background"
fi
rm -rf "$H/Wallpapers"
mv "$H/Wallpapers.bak" "$H/Wallpapers"

printf '%s\n' "dynamic" >"$H/.config/hyprluggage/.current-theme"
: >"$APPLY_LOG"
: >"$NOTIFY_LOG"
: >"$HYPRLUGGAGE_TEST_LOG"
if PATH="$NO_QS_PATH" bash "$CHANGE"; then
	ok "change-theme on dynamic exits 0"
else
	fail "change-theme on dynamic exited non-zero"
fi
if grep -q '^matugen ' "$APPLY_LOG"; then
	ok "change-theme on dynamic runs Matugen"
else
	fail "change-theme on dynamic did not run Matugen"
fi

mv "$H/Wallpapers" "$H/Wallpapers.bak"
mkdir -p "$H/Wallpapers"
: >"$NOTIFY_LOG"
if PATH="$NO_QS_PATH" bash "$CHANGE"; then
	fail "change-theme on dynamic with empty ~/Wallpapers exited 0"
else
	status=$?
	[[ "$status" -eq 1 ]] && ok "change-theme on dynamic with empty ~/Wallpapers exits 1" || fail "change-theme empty dynamic exit $status"
fi
sleep 0.2
if grep -q "No Wallpapers Found" "$NOTIFY_LOG"; then
	ok "change-theme on dynamic with empty ~/Wallpapers notifies"
else
	fail "change-theme empty dynamic did not notify"
fi
rm -rf "$H/Wallpapers"
mv "$H/Wallpapers.bak" "$H/Wallpapers"

if grep -Fq 'refresh_dynamic_session()' "$ROOT/.config/hypr/scripts/wallpaper-lib.sh"; then
	ok "wallpaper-lib.sh defines refresh_dynamic_session"
else
	fail "wallpaper-lib.sh does not define refresh_dynamic_session"
fi
if grep -Fq 'refresh_dynamic_session' "$ROOT/.config/rofi/scripts/wallPicker"; then
	ok "wallPicker calls refresh_dynamic_session"
else
	fail "wallPicker does not call refresh_dynamic_session"
fi
if grep -Fq 'refresh_dynamic_session' "$ROOT/.config/rofi/scripts/selectWall"; then
	ok "selectWall calls refresh_dynamic_session"
else
	fail "selectWall does not call refresh_dynamic_session"
fi
if grep -Fq 'refresh_dynamic_session' "$ROOT/.config/hypr/scripts/change-theme"; then
	ok "change-theme calls refresh_dynamic_session"
else
	fail "change-theme does not call refresh_dynamic_session"
fi

if grep -Fq 'exec "$HOME/.config/hypr/scripts/change-theme"' "$ROOT/.config/waybar/scripts/random-wall"; then
	ok "random-wall execs change-theme"
else
	fail "random-wall does not exec change-theme"
fi

if grep -q 'rofi -i -dmenu' "$ROOT/.config/hypr/scripts/cycle-wallpaper"; then
	fail "cycle-wallpaper still opens the old rofi picker"
else
	ok "cycle-wallpaper no longer contains rofi -i -dmenu"
fi

cat >"$T/bin/hypr-qs-theme" <<EOF
#!/bin/bash
printf 'qs %s\n' "\$*" >"$marker"
EOF
chmod +x "$T/bin/hypr-qs-theme"
rm -f "$marker"
printf '%s\n' "dynamic" >"$H/.config/hyprluggage/.current-theme"
if PATH="$NO_QS_PATH" bash "$CYCLE"; then
	ok "cycle-wallpaper with no args exited 0"
else
	fail "cycle-wallpaper with no args exited non-zero"
fi
if [[ -f "$marker" ]] && grep -qx 'qs --wallpaper' "$marker"; then
	ok "cycle-wallpaper with no args execs hypr-qs-theme --wallpaper"
else
	fail "cycle-wallpaper with no args did not exec hypr-qs-theme --wallpaper: $(cat "$marker" 2>/dev/null || true)"
fi

if grep -q 'Super+Shift+Space' "$ROOT/.config/systemd/user/waybar.service"; then
	fail "waybar.service still mentions Super+Shift+Space"
else
	ok "waybar.service does not mention Super+Shift+Space"
fi

if ((fails)); then
	echo "$fails failed"
	exit 1
fi
echo "all checks passed"
exit 0

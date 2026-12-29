#!/bin/bash
# Optional test for hypr-qs-theme --print-manifest and hooks/70-quickshell.sh.
# Fake HOME under /tmp. No Quickshell, no Hyprland.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LAUNCHER="$ROOT/.local/bin/hypr-qs-theme"
HOOK="$ROOT/install/themes/hooks/70-quickshell.sh"
HYPRLUGGAGE="$ROOT/install/themes/hyprluggage"

T="$(mktemp -d /tmp/quickshell-theme-test-XXXXXX)"
trap 'rm -rf "$T"' EXIT
H="$T/home"
fails=0
fail() { echo "FAIL: $*" >&2; fails=$((fails + 1)); }
ok() { echo "OK: $*"; }

hex='^#[0-9a-f]{6}$'

mkdir -p "$H/.config/hypr/scripts" "$H/.config/hyprluggage" "$H/.local/state/hyprluggage" "$H/.local/bin" "$T/bin" "$T/runtime"
cat >"$T/bin/rofi" <<'EOF'
#!/bin/bash
exit 0
EOF
chmod +x "$T/bin/rofi"
cp "$ROOT/.config/hypr/scripts/hyprluggage-dir" "$H/.config/hypr/scripts/hyprluggage-dir"
chmod +x "$H/.config/hypr/scripts/hyprluggage-dir"
printf '%s\n' "$ROOT" >"$H/.local/state/hyprluggage/dir"
printf '%s\n' "tokyo-night" >"$H/.config/hyprluggage/.current-theme"

# PATH with the usual tools, but without quickshell.
for f in /usr/bin/* /bin/*; do
	base=$(basename "$f")
	[[ "$base" == quickshell ]] && continue
	[[ -e "$T/bin/$base" ]] && continue
	ln -s "$f" "$T/bin/$base" 2>/dev/null || true
done
NO_QS_PATH="$T/bin"

if ! manifest=$(HOME="$H" XDG_STATE_HOME="$H/.local/state" PATH="$NO_QS_PATH" bash "$LAUNCHER" --print-manifest); then
	fail "hypr-qs-theme --print-manifest exited non-zero"
	echo "$fails failed"
	exit 1
fi

if ! printf '%s\n' "$manifest" | jq -e . >/dev/null; then
	fail "manifest is not valid JSON"
else
	ok "manifest is valid JSON"
fi

current=$(printf '%s\n' "$manifest" | jq -r '.current')
[[ "$current" == "tokyo-night" ]] && ok "manifest current is tokyo-night" || fail "manifest current is '$current'"

apply=$(printf '%s\n' "$manifest" | jq -r '.apply')
[[ "$apply" == "$ROOT/install/themes/hyprluggage" ]] && ok "manifest apply path" || fail "manifest apply is '$apply'"

for name in dynamic catppuccin coffee everforest gruvbox jade kanagawa monochrome nordic octarine rose-pine tokyo-night; do
	if printf '%s\n' "$manifest" | jq -e --arg n "$name" '.themes[] | select(.name == $n)' >/dev/null; then
		ok "manifest includes $name"
	else
		fail "manifest missing $name"
	fi
done

bad_colors=$(printf '%s\n' "$manifest" | jq -r '
	.themes[]
	| [.background, .foreground, .accent, .swatches[]]
	| .[]
' | grep -Ev "$hex" || true)
if [[ -n "$bad_colors" ]]; then
	fail "manifest has non #rrggbb colors: $bad_colors"
else
	ok "manifest colors are #rrggbb"
fi

empty_swatches=$(printf '%s\n' "$manifest" | jq '[.themes[] | select((.swatches | length) != 8)] | length')
[[ "$empty_swatches" == "0" ]] && ok "every theme has 8 swatches" || fail "$empty_swatches themes do not have 8 swatches"

run_hook() {
	local theme="$1" root="$2"
	rm -rf "$H/.config/hyprluggage" "$H/.local/state/hyprluggage"
	mkdir -p "$H/.config/hyprluggage" "$H/.local/state/hyprluggage"
	ln -sfn "$root" "$H/.config/hyprluggage/current"
	printf '%s\n' "$theme" >"$H/.config/hyprluggage/.current-theme"
	if ! HOME="$H" XDG_STATE_HOME="$H/.local/state" XDG_RUNTIME_DIR="$T/runtime" CURRENT_LINK="$H/.config/hyprluggage/current" bash "$HOOK"; then
		fail "70-quickshell.sh exited non-zero for $theme"
		return
	fi
	local colors="$H/.local/state/hyprluggage/quickshell-colors.json"
	if [[ ! -f "$colors" ]]; then
		fail "70-quickshell.sh wrote no colors file for $theme"
		return
	fi
	if ! jq -e . "$colors" >/dev/null; then
		fail "quickshell-colors.json is invalid for $theme"
		return
	fi
	local bad
	bad=$(jq -r '[.background, .foreground, .accent, .surface, .muted, .colors[]] | .[]' "$colors" | grep -Ev "$hex" || true)
	if [[ -n "$bad" ]]; then
		fail "hook colors for $theme are not #rrggbb: $bad"
		return
	fi
	local got
	got=$(jq -r '.theme' "$colors")
	[[ "$got" == "$theme" ]] || fail "hook theme for $theme is '$got'"
	ok "hook wrote valid colors for $theme"
}

run_hook tokyo-night "$ROOT/themes/tokyo-night"
run_hook catppuccin "$ROOT/themes/catppuccin"

# Restore fake HOME bits the hook test rewrote.
mkdir -p "$H/.config/hyprluggage" "$H/.local/state/hyprluggage" "$H/.config/rofi/scripts" "$H/.local/bin"
printf '%s\n' "$ROOT" >"$H/.local/state/hyprluggage/dir"
printf '%s\n' "tokyo-night" >"$H/.config/hyprluggage/.current-theme"

marker="$T/picker.marker"
cat >"$H/.config/rofi/scripts/themePicker" <<EOF
#!/bin/bash
printf 'rofi\n' >"$marker"
EOF
chmod +x "$H/.config/rofi/scripts/themePicker"

rm -f "$marker"
if HOME="$H" XDG_STATE_HOME="$H/.local/state" XDG_RUNTIME_DIR="$T/runtime" PATH="$NO_QS_PATH" bash "$LAUNCHER"; then
	:
else
	fail "hypr-qs-theme fallback exited non-zero"
fi
if [[ -f "$marker" ]]; then
	ok "hypr-qs-theme falls back to the fake rofi picker"
else
	fail "hypr-qs-theme did not run the fake rofi picker"
fi

rm -f "$marker"
if HOME="$H" XDG_STATE_HOME="$H/.local/state" XDG_RUNTIME_DIR="$T/runtime" PATH="$NO_QS_PATH" bash "$LAUNCHER" --no-fallback; then
	fail "hypr-qs-theme --no-fallback exited 0 without quickshell"
else
	status=$?
	[[ "$status" -eq 1 ]] && ok "hypr-qs-theme --no-fallback exits 1" || fail "hypr-qs-theme --no-fallback exit $status"
fi
if [[ -f "$marker" ]]; then
	fail "hypr-qs-theme --no-fallback ran the fake rofi picker"
else
	ok "hypr-qs-theme --no-fallback did not run the fake picker"
fi

rm -f "$marker"
if HOME="$H" PATH="$NO_QS_PATH" bash "$HYPRLUGGAGE" switch --rofi; then
	:
else
	fail "hyprluggage switch --rofi exited non-zero"
fi
if [[ -f "$marker" ]]; then
	ok "hyprluggage switch --rofi reaches the fake picker"
else
	fail "hyprluggage switch --rofi did not run the fake picker"
fi

qs_marker="$T/qs.marker"
cat >"$H/.local/bin/hypr-qs-theme" <<EOF
#!/bin/bash
printf 'qs\n' >"$qs_marker"
EOF
chmod +x "$H/.local/bin/hypr-qs-theme"
rm -f "$qs_marker" "$marker"
if HOME="$H" PATH="$NO_QS_PATH" bash "$HYPRLUGGAGE" switch; then
	:
else
	fail "hyprluggage switch exited non-zero"
fi
if [[ -f "$qs_marker" && ! -f "$marker" ]]; then
	ok "hyprluggage switch reaches hypr-qs-theme"
else
	fail "hyprluggage switch did not reach hypr-qs-theme"
fi

if grep -q 'SUPER + CTRL + SHIFT + SPACE' "$ROOT/.config/hypr/bindings.lua" ||
	grep -q 'SUPER + ALT + up' "$ROOT/.config/hypr/bindings.lua"; then
	fail "bindings.lua still has a removed theme or wallpaper chord"
else
	ok "bindings.lua dropped the old theme switcher and theme-background picker chords"
fi

if ((fails)); then
	echo "$fails failed"
	exit 1
fi
echo "all checks passed"
exit 0

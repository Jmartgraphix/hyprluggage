#!/bin/bash
# Optional test for hypr-qs-theme --print-manifest and hooks/70-quickshell.sh.
# Fake HOME under /tmp. No Quickshell, no Hyprland.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LAUNCHER="$ROOT/.local/bin/hypr-qs-theme"
HOOK="$ROOT/install/themes/hooks/70-quickshell.sh"

T="$(mktemp -d /tmp/quickshell-theme-test-XXXXXX)"
trap 'rm -rf "$T"' EXIT
H="$T/home"
fails=0
fail() { echo "FAIL: $*" >&2; fails=$((fails + 1)); }
ok() { echo "OK: $*"; }

hex='^#[0-9a-f]{6}$'

mkdir -p "$H/.config/hypr/scripts" "$H/.config/hyprluggage" "$H/.local/state/hyprluggage"
cp "$ROOT/.config/hypr/scripts/hyprluggage-dir" "$H/.config/hypr/scripts/hyprluggage-dir"
chmod +x "$H/.config/hypr/scripts/hyprluggage-dir"
printf '%s\n' "$ROOT" >"$H/.local/state/hyprluggage/dir"
printf '%s\n' "tokyo-night" >"$H/.config/hyprluggage/.current-theme"

if ! manifest=$(HOME="$H" XDG_STATE_HOME="$H/.local/state" bash "$LAUNCHER" --print-manifest); then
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
	if ! HOME="$H" XDG_STATE_HOME="$H/.local/state" CURRENT_LINK="$H/.config/hyprluggage/current" bash "$HOOK"; then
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

if ((fails)); then
	echo "$fails failed"
	exit 1
fi
echo "all checks passed"
exit 0

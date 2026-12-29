#!/bin/bash
# Optional: write Quickshell theme colors for later panels and the theme switcher.
# Always exits 0 so a missing file or jq never breaks a theme switch.
# Writes even when Quickshell is not installed, so the bridge exists before
# the first `hypr-qs-theme` launch.

set -u

CURRENT_LINK="${CURRENT_LINK:-$HOME/.config/hyprluggage/current}"
state_home="${XDG_STATE_HOME:-$HOME/.local/state}"
state_dir="$state_home/hyprluggage"
out="$state_dir/quickshell-colors.json"

DEFAULT_BG="#1a1b26"
DEFAULT_FG="#c0caf5"
DEFAULT_ACCENT="#7aa2f7"
DEFAULT_SURFACE="#24283b"
DEFAULT_MUTED="#565f89"

norm_hex() {
	local h="${1:-}"
	h="${h,,}"
	if [[ "$h" =~ ^#[0-9a-f]{6}$ ]]; then
		printf '%s\n' "$h"
		return 0
	fi
	return 1
}

alacritty_key() {
	local file="$1" section="$2" key="$3"
	[[ -f "$file" ]] || return 0
	awk -v want_section="$section" -v want_key="$key" '
		/^[[:space:]]*\[/ {
			line = $0
			sub(/[[:space:]]*#.*$/, "", line)
			gsub(/^[[:space:]]+|[[:space:]]+$/, "", line)
			in_section = (line == want_section)
			next
		}
		in_section && $0 ~ ("^[[:space:]]*" want_key "[[:space:]]*=") {
			if (match($0, /#[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]/)) {
				print tolower(substr($0, RSTART, 7))
				exit
			}
		}
	' "$file"
}

rofi_primary() {
	local file="$1"
	[[ -f "$file" ]] || return 0
	awk '$1 == "primary:" && match($0, /#[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]/) {
		print tolower(substr($0, RSTART, 7)); exit
	}' "$file"
}

border_primary() {
	local file="$1"
	[[ -f "$file" ]] || return 0
	sed -nE 's/^[[:space:]]*active_border[[:space:]]*=[[:space:]]*"rgba?\(([0-9a-fA-F]{6}).*/#\L\1/p' "$file" | head -n1
}

wal_color() {
	local json="$1" key="$2" value
	[[ -f "$json" ]] || return 0
	command -v jq >/dev/null 2>&1 || return 0
	value=$(jq -r --arg k "$key" '.colors[$k] // empty' "$json" 2>/dev/null || true)
	norm_hex "$value" || true
}

trim() {
	local t="$1"
	t="${t//$'\r'/}"
	t="${t#"${t%%[![:space:]]*}"}"
	t="${t%"${t##*[![:space:]]}"}"
	printf '%s' "$t"
}

command -v jq >/dev/null 2>&1 || exit 0

alacritty="$CURRENT_LINK/.config/alacritty/colors.toml"
rofi="$CURRENT_LINK/.config/rofi/colors.rasi"
hypr="$CURRENT_LINK/.config/hypr/theme/colors.lua"
wal="$CURRENT_LINK/.cache/wal/colors.json"

bg=$(alacritty_key "$alacritty" "[colors.primary]" "background")
fg=$(alacritty_key "$alacritty" "[colors.primary]" "foreground")
accent=$(rofi_primary "$rofi")
[[ -n "$accent" ]] || accent=$(border_primary "$hypr")
bg=$(norm_hex "$bg" || true)
fg=$(norm_hex "$fg" || true)
accent=$(norm_hex "$accent" || true)
[[ -n "$bg" ]] || bg="$DEFAULT_BG"
[[ -n "$fg" ]] || fg="$DEFAULT_FG"
[[ -n "$accent" ]] || accent="$DEFAULT_ACCENT"

surface=$(wal_color "$wal" "color0")
[[ -n "$surface" ]] || surface="$bg"
muted=$(wal_color "$wal" "color8")
if [[ -z "$muted" ]]; then
	muted=$(alacritty_key "$alacritty" "[colors.bright]" "black")
	muted=$(norm_hex "$muted" || true)
fi
[[ -n "$muted" ]] || muted="$DEFAULT_MUTED"
[[ -n "$surface" ]] || surface="$DEFAULT_SURFACE"

swatches=()
if [[ -f "$wal" ]]; then
	for i in 0 1 2 3 4 5 6 7; do
		value=$(wal_color "$wal" "color$i")
		if [[ -z "$value" ]]; then
			swatches=()
			break
		fi
		swatches+=("$value")
	done
fi
if [[ ${#swatches[@]} -ne 8 ]]; then
	swatches=()
	for key in black red green yellow blue magenta cyan white; do
		value=$(alacritty_key "$alacritty" "[colors.normal]" "$key")
		value=$(norm_hex "$value" || true)
		[[ -n "$value" ]] || value="$fg"
		swatches+=("$value")
	done
fi

theme=$(trim "$(cat "$HOME/.config/hyprluggage/.current-theme" 2>/dev/null || true)")
[[ -n "$theme" ]] || theme="dynamic"

mkdir -p "$state_dir" || exit 0

tmp="$state_dir/.quickshell-colors.json.$$"
swatch_json=$(printf '%s\n' "${swatches[@]}" | jq -R . | jq -s .) || exit 0
if ! jq -n \
	--arg theme "$theme" \
	--arg background "$bg" \
	--arg foreground "$fg" \
	--arg accent "$accent" \
	--arg surface "$surface" \
	--arg muted "$muted" \
	--argjson colors "$swatch_json" \
	'{theme:$theme,background:$background,foreground:$foreground,accent:$accent,surface:$surface,muted:$muted,colors:$colors}' \
	>"$tmp"; then
	rm -f "$tmp"
	exit 0
fi
if mv -f "$tmp" "$out"; then
	shell_ipc="$HOME/.local/bin/hypr-shell"
	if [[ -x "$shell_ipc" ]]; then
		payload=$(jq -c . "$out" 2>/dev/null) || payload=""
		[[ -n "$payload" ]] && "$shell_ipc" -q shell applyColors "$payload" >/dev/null 2>&1 || true
	fi
else
	rm -f "$tmp"
fi
exit 0

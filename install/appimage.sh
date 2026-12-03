#!/bin/bash
# hyprluggage appimage install|remove|list|update
# User AppImages, no root. Sourced by install/themes/hyprluggage and
# runnable on its own so the tests can skip the rest of the CLI.
# APPIMAGE_FUSE2=missing|present overrides the FUSE2 probe (tests).

_appimage_warn() {
	if declare -F warn >/dev/null; then
		warn "$*"
	else
		printf 'warning: %s\n' "$*" >&2
	fi
}

_appimage_err() {
	if declare -F err >/dev/null; then
		err "$*"
	else
		printf 'error: %s\n' "$*" >&2
	fi
}

_appimage_ok() {
	if declare -F ok >/dev/null; then
		ok "$1"
	else
		printf '[OK] %s\n' "$1"
	fi
}

_appimage_paths() {
	local name="$1" payload="$2" extra="${3:-}"
	printf '  AppImage: %s\n' "$payload"
	printf '  Command:  %s\n' "$HOME/.local/bin/$name"
	printf '  Desktop:  %s\n' "$HOME/.local/share/applications/$name.desktop"
	if [[ -n "$extra" ]]; then
		printf '  %s\n' "$extra"
	fi
}

# omacal_6.12.0_amd64.AppImage -> omacal
appimage_default_name() {
	local base="$1" lower token
	base=$(basename -- "$base")
	lower=$(printf '%s' "$base" | tr '[:upper:]' '[:lower:]')
	if [[ "$lower" == *.appimage ]]; then
		base="${base:0:${#base}-9}"
	fi
	token="${base%%_*}"
	token="${token%%-*}"
	printf '%s' "$token" | tr '[:upper:]' '[:lower:]'
}

appimage_valid_name() {
	local name="$1"
	[[ -n "$name" ]] || return 1
	case "$name" in
	*/* | *..*) return 1 ;;
	esac
	return 0
}

appimage_warn_fuse2() {
	case "${APPIMAGE_FUSE2:-auto}" in
	present) return 0 ;;
	missing) ;;
	*)
		if ldconfig -p 2>/dev/null | grep -q 'libfuse\.so\.2'; then
			return 0
		fi
		if [[ -e /usr/lib/libfuse.so.2 || -e /lib/libfuse.so.2 || -e /usr/lib64/libfuse.so.2 ]]; then
			return 0
		fi
		if command -v pacman >/dev/null && pacman -Q fuse2 >/dev/null 2>&1; then
			return 0
		fi
		;;
	esac
	_appimage_warn "FUSE2 is not installed. AppImages need it: sudo pacman -S --needed fuse2"
}

appimage_refresh_menus() {
	if command -v update-desktop-database >/dev/null; then
		update-desktop-database "$HOME/.local/share/applications" >/dev/null 2>&1 || true
	fi
	rm -f "$HOME/.cache/rofi"* 2>/dev/null || true
}

appimage_record() {
	printf '%s\n' "$HOME/.local/share/hyprluggage/appimage/$1.icons"
}

appimage_copy_icons() {
	local root="$1" name="$2" src size ext dest record rootfs
	record=$(appimage_record "$name")
	mkdir -p "$(dirname "$record")" "$HOME/.local/share/icons/hicolor"
	: >"$record"
	rootfs="$root/squashfs-root"
	[[ -d "$rootfs" ]] || rootfs="$root"
	if [[ -d "$rootfs/usr/share/icons/hicolor" ]]; then
		while IFS= read -r -d '' src; do
			size=$(basename "$(dirname "$(dirname "$src")")")
			ext="${src##*.}"
			dest="$HOME/.local/share/icons/hicolor/$size/apps/$name.$ext"
			mkdir -p "$(dirname "$dest")"
			cp -f "$src" "$dest"
			printf '%s\n' "$dest" >>"$record"
		done < <(find "$rootfs/usr/share/icons/hicolor" -path '*/apps/*' -type f \( -name '*.png' -o -name '*.svg' \) -print0 2>/dev/null)
	fi
	[[ -s "$record" ]] && return 0
	src=$(find "$rootfs" -type f \( -iname "*${name}*.png" -o -iname "*${name}*.svg" -o -name '.DirIcon' \) -print -quit 2>/dev/null || true)
	[[ -n "$src" ]] || return 0
	ext="${src##*.}"
	if [[ "$ext" == svg ]]; then
		dest="$HOME/.local/share/icons/hicolor/scalable/apps/$name.svg"
	else
		dest="$HOME/.local/share/icons/hicolor/256x256/apps/$name.png"
	fi
	mkdir -p "$(dirname "$dest")"
	cp -f "$src" "$dest"
	printf '%s\n' "$dest" >>"$record"
}

appimage_try_icon() {
	local bin="$1" name="$2" tmp
	tmp=$(mktemp -d /tmp/appimage-feedback-extract-XXXXXX)
	if (
		cd "$tmp" && "$bin" --appimage-extract >/dev/null 2>&1
	); then
		appimage_copy_icons "$tmp" "$name" || true
	else
		_appimage_warn "could not extract an icon from $bin. The desktop entry uses Icon=$name."
	fi
	rm -rf "$tmp"
}

appimage_write_desktop() {
	local name="$1" title categories file
	title="${name^}"
	file="$HOME/.local/share/applications/$name.desktop"
	mkdir -p "$(dirname "$file")"
	if [[ "$name" == omacal ]]; then
		categories="Office;Calendar;"
	else
		categories="Utility;"
	fi
	{
		echo "[Desktop Entry]"
		echo "Type=Application"
		echo "Version=1.0"
		echo "Name=$title"
		echo "Exec=$name %f"
		echo "Icon=$name"
		echo "Terminal=false"
		echo "Categories=$categories"
		if [[ "$name" == omacal ]]; then
			echo "StartupWMClass=omacal"
		fi
		echo "Comment=Installed with hyprluggage appimage"
	} >"$file"
}

appimage_install() {
	local src="${1:-}" name="${2:-}" base dest link src_real current
	if [[ -z "$src" || ! -f "$src" || ! -r "$src" ]]; then
		_appimage_err "usage: hyprluggage appimage install <file> [name]"
		return 1
	fi
	if [[ -z "$name" ]]; then
		name=$(appimage_default_name "$src")
	fi
	if ! appimage_valid_name "$name"; then
		_appimage_err "refusing name: $name"
		return 1
	fi
	mkdir -p "$HOME/Applications" "$HOME/.local/bin" \
		"$HOME/.local/share/applications" \
		"$HOME/.local/share/icons/hicolor"
	base=$(basename -- "$src")
	dest="$HOME/Applications/$base"
	link="$HOME/.local/bin/$name"
	src_real=$(readlink -f "$src")
	current=""
	if [[ -L "$link" ]]; then
		current=$(readlink -f "$link" 2>/dev/null || true)
	fi
	if [[ -n "$current" && "$current" == "$src_real" && "$current" == "$HOME/Applications/"* ]]; then
		_appimage_ok "Already installed $name"
		_appimage_paths "$name" "$current"
		return 0
	fi
	if [[ -e "$link" || -L "$link" ]]; then
		current=""
		if [[ -L "$link" ]]; then
			current=$(readlink -f "$link" 2>/dev/null || true)
		fi
		if [[ "$current" != "$src_real" && "$current" != "$dest" ]]; then
			_appimage_err "$link exists and is not a symlink to this AppImage. Left it alone."
			return 1
		fi
	fi
	if [[ -e "$dest" && "$(readlink -f "$dest")" != "$src_real" ]]; then
		_appimage_err "refusing to overwrite $dest"
		return 1
	fi
	chmod +x "$src"
	if [[ "$src_real" != "$dest" ]]; then
		mv "$src" "$dest"
	fi
	chmod +x "$dest"
	ln -sfn "$dest" "$link"
	appimage_try_icon "$link" "$name"
	appimage_write_desktop "$name"
	appimage_refresh_menus
	appimage_warn_fuse2
	_appimage_ok "Installed $name"
	_appimage_paths "$name" "$dest"
}

appimage_remove() {
	local name="${1:-}" link target record icon file removed=0
	if ! appimage_valid_name "$name"; then
		_appimage_err "usage: hyprluggage appimage remove <name>"
		return 1
	fi
	link="$HOME/.local/bin/$name"
	if [[ -L "$link" ]]; then
		target=$(readlink -f "$link" 2>/dev/null || true)
		case "$target" in
		"$HOME/Applications"/*)
			rm -f "$link"
			rm -f "$target"
			removed=1
			;;
		esac
	fi
	file="$HOME/.local/share/applications/$name.desktop"
	if [[ -f "$file" ]] && grep -q 'Installed with hyprluggage appimage' "$file"; then
		rm -f "$file"
		removed=1
	fi
	record=$(appimage_record "$name")
	if [[ -f "$record" ]]; then
		while IFS= read -r icon; do
			[[ "$icon" == "$HOME/.local/share/icons/hicolor/"* ]] && rm -f "$icon"
		done <"$record"
		rm -f "$record"
		removed=1
	fi
	appimage_refresh_menus
	if [[ "$removed" -eq 1 ]]; then
		_appimage_ok "Removed $name"
	else
		_appimage_warn "$name is not installed with hyprluggage appimage"
	fi
}

appimage_list() {
	local link target found=0
	if [[ -d "$HOME/.local/bin" ]]; then
		for link in "$HOME/.local/bin"/*; do
			[[ -L "$link" ]] || continue
			target=$(readlink -f "$link" 2>/dev/null || true)
			[[ "$target" == "$HOME/Applications/"* ]] || continue
			printf '%s %s\n' "$(basename -- "$link")" "$target"
			found=1
		done
	fi
	if [[ "$found" -eq 0 ]]; then
		printf 'No user AppImages installed.\n' >&2
	fi
}

# True when some other command name already points at this payload.
appimage_others_point_at() {
	local path="$1" except="${2:-}" link target
	[[ -d "$HOME/.local/bin" ]] || return 1
	for link in "$HOME/.local/bin"/*; do
		[[ -L "$link" ]] || continue
		[[ -n "$except" && "$(basename -- "$link")" == "$except" ]] && continue
		target=$(readlink -f "$link" 2>/dev/null || true)
		[[ "$target" == "$path" ]] && return 0
	done
	return 1
}

# True when a process has the payload open or was started from it.
# Unreadable /proc is not a reason to refuse. Never signals the process.
appimage_payload_in_use() {
	local payload="$1" hit cmdfile
	[[ -d /proc ]] || return 1
	local -a cmdhits=()
	mapfile -t cmdhits < <(grep -F -l -s -a -- "$payload" /proc/[0-9]*/cmdline 2>/dev/null || true)
	for cmdfile in "${cmdhits[@]}"; do
		[[ "$cmdfile" == "/proc/$$/cmdline" ]] && continue
		return 0
	done
	hit=$(find /proc -path '/proc/[0-9]*/fd/*' -type l -lname "$payload" -print -quit 2>/dev/null || true)
	[[ -n "$hit" && "$hit" != /proc/$$/fd/* ]]
}

appimage_clear_recorded_icons() {
	local name="$1" record icon
	record=$(appimage_record "$name")
	[[ -f "$record" ]] || return 0
	while IFS= read -r icon; do
		[[ "$icon" == "$HOME/.local/share/icons/hicolor/"* ]] && rm -f -- "$icon"
	done <"$record"
	rm -f -- "$record"
}

appimage_update() {
	local src="${1:-}" name="${2:-}" derived=0
	local link current src_real base dest dest_real old_base stage payload previous desk
	if [[ -z "$src" || ! -f "$src" || ! -r "$src" ]]; then
		_appimage_err "usage: hyprluggage appimage update <file> [name]"
		return 1
	fi
	if [[ -z "$name" ]]; then
		name=$(appimage_default_name "$src")
		derived=1
	fi
	if ! appimage_valid_name "$name"; then
		_appimage_err "refusing name: $name"
		return 1
	fi
	link="$HOME/.local/bin/$name"
	if [[ -e "$link" && ! -L "$link" ]]; then
		_appimage_err "$link exists and is not a symlink. Left it alone."
		return 1
	fi
	current=""
	if [[ -L "$link" ]]; then
		current=$(readlink -f "$link" 2>/dev/null || true)
	fi
	if [[ ! -f "$current" || "$current" != "$HOME/Applications/"* ]]; then
		_appimage_err "$name is not installed with hyprluggage appimage"
		if [[ "$derived" -eq 1 ]]; then
			_appimage_err "Pass the installed name: hyprluggage appimage update <file> <name>"
		fi
		return 1
	fi
	src_real=$(readlink -f "$src")
	if [[ "$src_real" == "$current" ]]; then
		_appimage_ok "Already installed $name"
		_appimage_paths "$name" "$current"
		return 0
	fi
	base=$(basename -- "$src")
	dest="$HOME/Applications/$base"
	if [[ -e "$dest" ]]; then
		dest_real=$(readlink -f "$dest")
		if [[ "$dest_real" != "$src_real" && "$dest_real" != "$current" ]]; then
			_appimage_err "refusing to overwrite $dest"
			return 1
		fi
	fi
	if appimage_others_point_at "$dest" "$name"; then
		_appimage_err "refusing to overwrite $dest"
		return 1
	fi
	if appimage_payload_in_use "$current"; then
		_appimage_err "quit $name and run the update again"
		return 1
	fi
	mkdir -p "$HOME/Applications"
	stage=$(mktemp "$HOME/Applications/.appimage-update-XXXXXX") || return 1
	if ! mv -f "$src" "$stage"; then
		rm -f "$stage"
		_appimage_err "could not stage $src"
		return 1
	fi
	if ! chmod +x "$stage"; then
		rm -f "$stage"
		_appimage_err "could not mark the new AppImage executable"
		return 1
	fi
	old_base=$(basename -- "$current")
	previous=""
	if [[ "$base" == "$old_base" ]]; then
		if ! mv -f "$stage" "$current"; then
			rm -f "$stage"
			_appimage_err "could not replace $current"
			return 1
		fi
		chmod +x "$current"
		payload="$current"
	else
		if ! mv -f "$stage" "$dest"; then
			rm -f "$stage"
			_appimage_err "could not place $dest"
			return 1
		fi
		chmod +x "$dest"
		if ! ln -sfn "$dest" "$link"; then
			rm -f "$dest"
			_appimage_err "could not point $link at $dest"
			return 1
		fi
		if [[ "$(readlink -f "$link" 2>/dev/null || true)" != "$(readlink -f "$dest")" ]]; then
			ln -sfn "$current" "$link" 2>/dev/null || true
			rm -f "$dest"
			_appimage_err "could not point $link at $dest"
			return 1
		fi
		payload="$(readlink -f "$dest")"
		if [[ -f "$current" && "$current" == "$HOME/Applications/"* ]] && ! appimage_others_point_at "$current" "$name"; then
			rm -f "$current"
			previous="Previous: $current (removed)"
		fi
	fi
	appimage_clear_recorded_icons "$name"
	appimage_try_icon "$link" "$name"
	desk="$HOME/.local/share/applications/$name.desktop"
	if [[ ! -f "$desk" ]] || grep -q 'Installed with hyprluggage appimage' "$desk"; then
		appimage_write_desktop "$name"
	fi
	appimage_refresh_menus
	appimage_warn_fuse2
	_appimage_ok "Updated $name"
	_appimage_paths "$name" "$payload" "$previous"
}

cmd_appimage() {
	local sub="${1:-}"
	case "$sub" in
	install)
		shift
		appimage_install "$@"
		;;
	remove)
		shift
		appimage_remove "$@"
		;;
	list)
		appimage_list
		;;
	update)
		shift
		appimage_update "$@"
		;;
	*)
		_appimage_err "usage: hyprluggage appimage install <file> [name] | remove <name> | list | update <file> [name]"
		return 1
		;;
	esac
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
	set -euo pipefail
	cmd_appimage "$@"
fi

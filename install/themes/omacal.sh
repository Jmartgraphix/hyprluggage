#!/bin/bash
# Shared OmaCal detection and the one-time restart. Sourced by the theme
# hook and by `hyprluggage` (doctor). The hook arms the theme path even when
# OmaCal is not detected; `omacal_installed` is for doctor and the restart.

# True when this user has OmaCal. The upstream installer puts a binary on
# PATH, but an AppImage or Flatpak often does not: the app still creates
# com.omacal.app's data dir on first launch, and that is enough.
# OMACAL_NO_SYSTEM=1 skips system locations and a running process (the tests).
omacal_installed() {
	command -v omacal &>/dev/null && return 0
	[[ -x "$HOME/.local/bin/omacal" ]] && return 0
	[[ -d "$HOME/.local/share/com.omacal.app" ]] && return 0
	[[ -d "$HOME/.var/app/com.omacal.app" ]] && return 0
	local d f appimage name comm
	local -a dirs=(
		"$HOME/.local/share/applications"
		"$HOME/.local/share/flatpak/exports/share/applications"
	)
	if [[ -z "${OMACAL_NO_SYSTEM:-}" ]]; then
		dirs+=(
			/usr/share/applications
			/usr/local/share/applications
			/var/lib/flatpak/exports/share/applications
		)
	fi
	for d in "${dirs[@]}"; do
		[[ -d "$d" ]] || continue
		for f in "$d"/*omacal*.desktop "$d"/*OmaCal*.desktop "$d"/com.omacal.app.desktop; do
			[[ -e "$f" ]] && return 0
		done
	done
	for appimage in "$HOME/.local/bin"/omacal*.AppImage "$HOME/Applications"/omacal*.AppImage; do
		[[ -x "$appimage" ]] && return 0
	done
	[[ -n "${OMACAL_NO_SYSTEM:-}" ]] && return 1
	if command -v flatpak &>/dev/null && flatpak info com.omacal.app &>/dev/null; then
		return 0
	fi
	for comm in /proc/[0-9]*/comm; do
		[[ -r "$comm" ]] || continue
		name=$(cat "$comm" 2>/dev/null) || continue
		[[ "$name" == *omacal* || "$name" == *OmaCal* ]] && return 0
	done
	return 1
}

# PIDs of a running OmaCal, one per line. OMACAL_PIDS (set, even empty) is
# the test override and skips /proc. Never matches this hook's own argv.
omacal_pids() {
	local comm name pid cmd self
	if [[ -n "${OMACAL_PIDS+x}" ]]; then
		for pid in $OMACAL_PIDS; do
			[[ -n "$pid" ]] && printf '%s\n' "$pid"
		done
		return 0
	fi
	[[ -n "${OMACAL_NO_SYSTEM:-}" ]] && return 0
	self=$$
	for comm in /proc/[0-9]*/comm; do
		[[ -r "$comm" ]] || continue
		pid=${comm#/proc/}
		pid=${pid%/comm}
		[[ "$pid" == "$self" || "$pid" == "$PPID" ]] && continue
		cmd=$(tr '\0' ' ' <"/proc/$pid/cmdline" 2>/dev/null || true)
		[[ "$cmd" == *60-omacal.sh* || "$cmd" == *omacal-theme-test* || "$cmd" == *omacal-theme-arm* ]] && continue
		name=$(cat "$comm" 2>/dev/null) || continue
		if [[ "$name" == *omacal* || "$name" == *OmaCal* ]]; then
			printf '%s\n' "$pid"
			continue
		fi
		if [[ "$cmd" == *com.omacal.app* ]]; then
			printf '%s\n' "$pid"
			continue
		fi
		if [[ "$cmd" == *.AppImage* && "$cmd" == *[Oo]macal* ]]; then
			printf '%s\n' "$pid"
		fi
	done
	return 0
}

omacal_running() {
	local pid
	pid=$(omacal_pids | head -n 1)
	[[ -n "$pid" ]]
}

# A shell-quoted command that starts the same OmaCal the running instance
# uses. OMACAL_LAUNCHER overrides detection (tests).
omacal_launch_cmd() {
	local pid cmd exe bin d f
	if [[ -n "${OMACAL_LAUNCHER:-}" ]]; then
		printf '%q' "$OMACAL_LAUNCHER"
		return 0
	fi
	pid=$(omacal_pids | head -n 1)
	if [[ -n "$pid" && -r "/proc/$pid/cmdline" ]]; then
		cmd=$(tr '\0' ' ' <"/proc/$pid/cmdline" 2>/dev/null || true)
		if [[ "$cmd" == *flatpak* && "$cmd" == *com.omacal.app* ]]; then
			printf '%q ' flatpak run com.omacal.app
			return 0
		fi
		bin=${cmd%% *}
		if [[ "$bin" == *.AppImage && -x "$bin" ]]; then
			printf '%q' "$bin"
			return 0
		fi
		exe=$(readlink -f "/proc/$pid/exe" 2>/dev/null || true)
		if [[ -n "$exe" && -x "$exe" && "$(basename "$exe")" == *[Oo]macal* ]]; then
			printf '%q' "$exe"
			return 0
		fi
	fi
	if command -v omacal &>/dev/null; then
		printf '%q' "$(command -v omacal)"
		return 0
	fi
	if [[ -x "$HOME/.local/bin/omacal" ]]; then
		printf '%q' "$HOME/.local/bin/omacal"
		return 0
	fi
	for bin in "$HOME/.local/bin"/omacal*.AppImage "$HOME/Applications"/omacal*.AppImage; do
		if [[ -x "$bin" ]]; then
			printf '%q' "$bin"
			return 0
		fi
	done
	if [[ -z "${OMACAL_NO_SYSTEM:-}" ]] && command -v flatpak &>/dev/null && flatpak info com.omacal.app &>/dev/null; then
		printf '%q ' flatpak run com.omacal.app
		return 0
	fi
	local -a dirs=(
		"$HOME/.local/share/applications"
		"$HOME/.local/share/flatpak/exports/share/applications"
	)
	if [[ -z "${OMACAL_NO_SYSTEM:-}" ]]; then
		dirs+=(/usr/share/applications /usr/local/share/applications /var/lib/flatpak/exports/share/applications)
	fi
	if command -v gtk-launch &>/dev/null; then
		for d in "${dirs[@]}"; do
			for f in "$d"/com.omacal.app.desktop "$d"/omacal.desktop "$d"/*omacal*.desktop; do
				if [[ -f "$f" ]]; then
					printf '%q ' gtk-launch "$(basename "$f" .desktop)"
					return 0
				fi
			done
		done
	fi
	return 1
}

_omacal_pids_alive() {
	local pid alive=0
	for pid in "$@"; do
		[[ -d "/proc/$pid" ]] && alive=1
	done
	[[ "$alive" == 1 ]]
}

# Quit the running OmaCal with its own launcher, then start it again.
# Never SIGKILL. If it does not exit, do not start a second copy.
# OMACAL_QUIT_CMD overrides the quit invocation (tests).
omacal_restart_running() {
	local cmd pid i
	local -a pids=()
	while IFS= read -r pid; do
		[[ -n "$pid" ]] && pids+=("$pid")
	done < <(omacal_pids)
	[[ ${#pids[@]} -gt 0 ]] || return 0
	cmd=$(omacal_launch_cmd) || return 0
	[[ -n "$cmd" ]] || return 0
	if [[ -n "${OMACAL_QUIT_CMD:-}" ]]; then
		bash -c "$OMACAL_QUIT_CMD" || true
	else
		bash -c "$cmd --quit" || true
	fi
	i=0
	while [[ "$i" -lt 50 ]]; do
		_omacal_pids_alive "${pids[@]}" || break
		sleep 0.1
		i=$((i + 1))
	done
	if _omacal_pids_alive "${pids[@]}"; then
		for pid in "${pids[@]}"; do
			if [[ -d "/proc/$pid" ]]; then
				kill -TERM "$pid" 2>/dev/null || true
			fi
		done
		i=0
		while [[ "$i" -lt 20 ]]; do
			_omacal_pids_alive "${pids[@]}" || break
			sleep 0.1
			i=$((i + 1))
		done
	fi
	if _omacal_pids_alive "${pids[@]}"; then
		return 0
	fi
	if [[ -z "${OMACAL_LAUNCHER:-}" && -z "${OMACAL_NO_UWSM:-}" ]] && command -v uwsm &>/dev/null; then
		setsid uwsm app -- bash -c "$cmd" >/dev/null 2>&1 &
	elif command -v setsid &>/dev/null; then
		setsid bash -c "$cmd" >/dev/null 2>&1 &
	else
		bash -c "$cmd" >/dev/null 2>&1 &
	fi
	disown 2>/dev/null || true
}

# Link and enable the login oneshot. No greetd, no wayvnc, no other units.
ensure_omacal_theme_unit() {
	local repo="${1:-}" src dest unit_dir
	[[ -n "$repo" ]] || return 0
	src="$repo/.config/systemd/user/hyprluggage-omacal-theme.service"
	[[ -f "$src" ]] || return 0
	unit_dir="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
	dest="$unit_dir/hyprluggage-omacal-theme.service"
	mkdir -p "$unit_dir" || return 0
	if [[ ! "$src" -ef "$dest" ]]; then
		# Relative, so the next stow still owns the link.
		ln -sfn "$(realpath --relative-to="$(dirname "$dest")" -- "$src")" "$dest" || return 0
	fi
	if systemctl --user daemon-reload &>/dev/null; then
		systemctl --user enable hyprluggage-omacal-theme.service &>/dev/null || true
	fi
}

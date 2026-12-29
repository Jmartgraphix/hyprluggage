#!/bin/bash
#|---/ /+---------------------+---/ /|#
#|--/ /-| Hyprluggage         |--/ /-|#
#|-/ /--| Noninteractive refresh |--/ |-|#
#|/ /---+---------------------+/ /---|#
#
# Used by `hyprluggage update` / `rollback`: core packages, stow, and pinned apps.
# Skips Cursor, shell chooser, optional apps, services prompts, themes.

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$DOTFILES/install/utils.sh"

export HYPRLUGGAGE_REFRESH=1
source "$DOTFILES/install/packages.sh"
source "$DOTFILES/install/stow.sh"

# Pinned apps from their own repos (pin lives in each installer)
source "$DOTFILES/install/hyprmath.sh"
install_hyprmath || warn "hyprmath refresh failed"
source "$DOTFILES/install/nmwire.sh"
install_nmwire || warn "nmwire refresh failed"

# Aether's custom apps dir cannot be a symlink — keep the Apply hook in sync
# on update/rollback (themes/install.sh also runs this on first install).
if [[ -x "$DOTFILES/install/themes/sync-aether-hook.sh" ]]; then
	"$DOTFILES/install/themes/sync-aether-hook.sh" || true
fi

# Arm the OmaCal theme path and enable the login unit. A pre-3.4.1
# rollback has no hook; skip it. No greetd, no wayvnc.
if [[ -x "$DOTFILES/install/themes/hooks/60-omacal.sh" ]]; then
	_om_link="${CURRENT_LINK:-$HOME/.config/hyprluggage/current}"
	if [[ ! -e "$_om_link" && ! -L "$_om_link" && -f "$DOTFILES/themes/octarine/.config/alacritty/colors.toml" ]]; then
		_om_link="$DOTFILES/themes/octarine"
	fi
	CURRENT_LINK="$_om_link" THEMES_DIR="$DOTFILES/themes" \
		bash "$DOTFILES/install/themes/hooks/60-omacal.sh" || true
fi
if [[ -f "$DOTFILES/install/themes/omacal.sh" ]]; then
	# shellcheck disable=SC1091
	source "$DOTFILES/install/themes/omacal.sh"
	ensure_omacal_theme_unit "$DOTFILES" || true
fi

# Resident Quickshell shell. The unit is pulled in by hyprluggage-session.target.
if [[ -f "$DOTFILES/.config/systemd/user/hyprluggage-shell.service" ]] && systemctl --user daemon-reload &>/dev/null; then
	if systemctl --user is-active -q hyprluggage-session.target; then
		systemctl --user restart hyprluggage-shell.service &>/dev/null || true
	fi
fi

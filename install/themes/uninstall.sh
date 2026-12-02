#!/bin/bash
#|---/ /+---------------------+---/ /|#
#|--/ /-| Hyprluggage         |--/ /-|#
#|-/ /--| Theme Uninstaller   |-/ /--|#
#|/ /---+---------------------+/ /---|#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
source "$DOTFILES_ROOT/install/utils.sh"

THEMES_DIR="$DOTFILES_ROOT/themes"
HYPRLUGGAGE_DIR="$HOME/.config/hyprluggage"

# ╭───────────────────────────────────────────────────────────────────────╮
# │ Functions                                                             │
# ╰───────────────────────────────────────────────────────────────────────╯

show_menu() {
    clear
    echo
    show_banner
    echo
    warn "Theme Uninstaller"
    echo
    echo "  1) Delete specific themes"
    echo "  2) Complete removal"
    echo "  3) Cancel"
    echo
    read -rp "  Select: " choice
    echo "$choice"
}

delete_themes() {
    local themes=()

    for dir in "$THEMES_DIR"/*; do
        [[ -d "$dir" ]] && themes+=("$(basename "$dir")")
    done

    [[ ${#themes[@]} -eq 0 ]] && { info "No themes found"; return 0; }

    local selected=""
    if [[ $HAS_GUM -eq 1 ]]; then
        info "Space to select, Enter to confirm"
        selected=$(printf '%s\n' "${themes[@]}" | gum choose --no-limit) || return 0
    else
        echo
        info "Available themes:"
        for i in "${!themes[@]}"; do
            echo "    $((i+1))) ${themes[$i]}"
        done
        echo
        read -rp "  Enter numbers (space-separated): " nums

        for num in $nums; do
            local idx=$((num-1))
            [[ $idx -ge 0 && $idx -lt ${#themes[@]} ]] && selected+="${themes[$idx]}"$'\n'
        done
    fi

    [[ -z "$selected" ]] && { info "Nothing selected"; return 0; }

    echo
    warn "Will delete:"
    echo "$selected" | while read -r t; do [[ -n "$t" ]] && echo "    $t"; done
    echo

    confirm "Continue?" || return 0

    while IFS= read -r theme; do
        [[ -z "$theme" ]] && continue
        rm -rf "${THEMES_DIR:?}/$theme"
        ok "Deleted $theme"
    done <<< "$selected"

    return 0
}

nuke_everything() {
    echo
    warn "COMPLETE REMOVAL"
    echo
    echo "  This will remove:"
    echo "    - Hyprluggage config ($HYPRLUGGAGE_DIR)"
    echo "    - Legacy theme file (~/.current-theme)"
    echo "    - Pywal cache symlink"
    echo "    - OmaCal theme link (if hyprluggage made it)"
    echo
    
    confirm "Continue?" || return 0
    
    echo
    read -rp "  Type 'yes' to confirm: " answer
    [[ "$answer" != "yes" ]] && { info "Cancelled"; return 0; }

    step "Removing"

    [[ -d "$HYPRLUGGAGE_DIR" ]] && rm -rf "$HYPRLUGGAGE_DIR" && ok "Hyprluggage config"
    [[ -f "$HOME/.current-theme" ]] && rm -f "$HOME/.current-theme" && ok "Legacy theme file"
    [[ -L "$HOME/.cache/wal/colors.json" ]] && rm -f "$HOME/.cache/wal/colors.json" && ok "Pywal symlink"
    if [[ -L "$HOME/.config/aether/custom/hyprluggage" || -d "$HOME/.config/aether/custom/hyprluggage" ]]; then
        rm -rf "$HOME/.config/aether/custom/hyprluggage" && ok "Aether apply hook"
    fi
    # OmaCal theme link: only if it is ours. rmdir never removes anything non-empty.
    om_store="$HOME/.local/state/hyprluggage/omacal-theme"
    om_link="$HOME/.local/state/omarchy/current/theme"
    if [[ -L "$om_link" && "$(readlink "$om_link")" == "$om_store" ]]; then
        rm -f "$om_link"
        rmdir "$HOME/.local/state/omarchy/current" "$HOME/.local/state/omarchy" 2>/dev/null || true
        ok "OmaCal theme link"
    fi
    if [[ -d "$om_store" ]]; then
        rm -rf "$om_store"
        rmdir "$HOME/.local/state/hyprluggage" 2>/dev/null || true
        ok "OmaCal theme file"
    fi

    echo
    ok "Complete removal done"
    echo
    info "Manual cleanup:"
    info "  - Remove PATH entry from shell rc file"
    info "  - Reload shell: source ~/.bashrc or ~/.zshrc"

    return 0
}

# ╭───────────────────────────────────────────────────────────────────────╮
# │ Main                                                                  │
# ╰───────────────────────────────────────────────────────────────────────╯

choice=$(show_menu)

case $choice in
    1) delete_themes ;;
    2) nuke_everything ;;
    3) info "Cancelled" ;;
    *) err "Invalid choice"; exit 1 ;;
esac

#!/bin/bash
# gtk - symlink colors for gtk3 and gtk4
for ver in "gtk-3.0" "gtk-4.0"; do
	src="$CURRENT_LINK/.config/$ver/colors.css"
	[[ -f "$src" ]] || continue
	src="$(readlink -f "$src")"
	mkdir -p "$HOME/.config/$ver"
	ln -sfn "$src" "$HOME/.config/$ver/colors.css"
done

# Kill nautilus (it doesn't auto-reload themes, needs restart)
killall nautilus 2>/dev/null || true

# Build the live color-reload module if this tree was updated without a refresh.
_gtk_build="$HOME/hyprluggage/install/gtk/build.sh"
if [[ -x "$HOME/.config/hypr/scripts/hyprluggage-dir" ]]; then
	_repo="$("$HOME/.config/hypr/scripts/hyprluggage-dir")"
	[[ -x "$_repo/install/gtk/build.sh" ]] && _gtk_build="$_repo/install/gtk/build.sh"
fi
[[ -x "$_gtk_build" ]] && "$_gtk_build" >/dev/null 2>&1 || true

# Trigger GTK theme reload for running GTK apps.
# Do NOT synthesize Escape here: if Super is still held from the theme-picker
# chord (Super+Shift+Space), Escape becomes Super+Escape → powermenu.
if command -v gsettings &>/dev/null; then
	current_theme=$(gsettings get org.gnome.desktop.interface gtk-theme 2>/dev/null | tr -d "'")
	[[ -n "$current_theme" ]] || current_theme="adw-gtk3-dark"
	# Setting the same value is a no-op; flip so GTK apps notice the theme.
	gsettings set org.gnome.desktop.interface gtk-theme "Adwaita" &>/dev/null || true
	sleep 0.2
	gsettings set org.gnome.desktop.interface gtk-theme "$current_theme" &>/dev/null || true
fi

command -v nwg-look &>/dev/null && nwg-look -a &>/dev/null || true
exit 0

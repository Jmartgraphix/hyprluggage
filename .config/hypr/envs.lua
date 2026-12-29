-- Environment + xwayland
-- hl.env only applies at compositor launch, not on reload.
-- Per-machine QT/HiDPI overrides: ~/.local/state/hyprluggage/envs-local.lua
-- (see: hyprluggage host envs)

local home = os.getenv("HOME") or ""

hl.env("MPD_HOST", home .. "/.config/mpd/socket")
hl.env("EDITOR", "nvim")
hl.env("GTK_THEME", "adw-gtk3-dark")
-- Live colors.css reload for running GTK3 apps such as Thunar (built by install/gtk/build.sh).
-- GTK4 has no module support. Only set this when the module exists, so GTK3 apps
-- don't warn "Failed to load module" on machines where the build was skipped.
local gtk_mod_dir = home .. "/.local/lib/hyprluggage/gtk-3.0"
local f = io.open(gtk_mod_dir .. "/3.0.0/modules/libhyprluggage-color-reload.so", "r")
if f then
	f:close()
	hl.env("GTK_PATH", gtk_mod_dir)
	hl.env("GTK_MODULES", "hyprluggage-color-reload")
end
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_STYLE_OVERRIDE", "kvantum")
hl.env("SDL_VIDEODRIVER", "wayland")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "wayland")
hl.env("OZONE_PLATFORM", "wayland")
hl.env("XDG_SESSION_TYPE", "wayland")

hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

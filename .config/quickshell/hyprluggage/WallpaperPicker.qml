import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons

Item {
	id: root

	signal closed()

	property var wallpapers: []
	property var items: []
	property string currentPath: ""
	property string applyPath: ""
	property string mode: "wallpaper"
	property string effect: "wallpaper"
	property string themeLabel: ""
	property bool manifestReady: false
	readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || ((Quickshell.env("HOME") || "") + "/.local/state")
	readonly property string manifestFile: Quickshell.env("HYPRLUGGAGE_QS_WALLPAPERS") || (stateHome + "/hyprluggage/quickshell-wallpapers.json")

	function mapItems() {
		var next = []
		for (var i = 0; i < wallpapers.length; i++) {
			var wall = wallpapers[i] || {}
			var path = wall.path || ""
			next.push({
				key: path,
				label: wall.label || path,
				image: wall.thumb || path,
				current: path !== "" && path === currentPath,
				section: wall.section || "",
				source: wall.source || "wallpapers",
				data: wall
			})
		}
		items = next
	}

	function parseManifest(raw) {
		var data
		try {
			data = JSON.parse(raw)
		} catch (e) {
			wallpapers = []
			items = []
			manifestReady = true
			return
		}
		currentPath = (data && typeof data.current === "string") ? data.current : ""
		applyPath = (data && typeof data.apply === "string") ? data.apply : ""
		mode = (data && typeof data.mode === "string") ? data.mode : "wallpaper"
		effect = (data && typeof data.effect === "string") ? data.effect : "wallpaper"
		themeLabel = (data && typeof data.themeLabel === "string") ? data.themeLabel : ""
		wallpapers = (data && Array.isArray(data.wallpapers)) ? data.wallpapers : []
		mapItems()
		manifestReady = true
	}

	function closePicker() {
		closed()
	}

	function applyItem(item) {
		if (!item || !item.key)
			return
		if (!applyPath) {
			closePicker()
			return
		}
		var source = item.source || (item.data && item.data.source) || "wallpapers"
		applyProc.command = [
			"systemd-run", "--user", "--quiet", "--collect",
			"-E", "WAYLAND_DISPLAY",
			"-E", "DISPLAY",
			"-E", "DBUS_SESSION_BUS_ADDRESS",
			"-E", "XDG_RUNTIME_DIR",
			"-E", "HYPRLAND_INSTANCE_SIGNATURE",
			applyPath, source, item.key
		]
		applyProc.startDetached()
		closePicker()
	}

	FileView {
		path: root.manifestFile
		watchChanges: false
		printErrors: false
		onLoaded: root.parseManifest(text())
		onLoadFailed: function(error) {
			if (error !== FileViewError.FileNotFound)
				console.warn("WallpaperPicker: could not read", path, FileViewError.toString(error))
			root.wallpapers = []
			root.items = []
			root.manifestReady = true
		}
	}

	Process {
		id: applyProc
	}

	ImageCarousel {
		items: root.items
		ready: root.manifestReady
		showSwatches: false
		emptyText: "No wallpapers"
		badgeText: root.manifestReady ? (root.effect === "recolor" ? "Recolors desktop" : "Wallpaper only") : ""
		onActivated: function(item) {
			root.applyItem(item)
		}
		onClosed: root.closePicker()
	}
}

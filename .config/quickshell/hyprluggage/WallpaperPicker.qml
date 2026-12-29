import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons

Item {
	id: root

	property var wallpapers: []
	property var items: []
	property string currentPath: ""
	property string applyPath: ""
	property string mode: "wallpaper"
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
		wallpapers = (data && Array.isArray(data.wallpapers)) ? data.wallpapers : []
		mapItems()
		manifestReady = true
	}

	function closePicker() {
		Qt.quit()
	}

	function applyItem(item) {
		if (!item || !item.key)
			return
		if (!applyPath) {
			closePicker()
			return
		}
		applyProc.command = [
			"systemd-run", "--user", "--quiet", "--collect",
			"-E", "WAYLAND_DISPLAY",
			"-E", "DISPLAY",
			"-E", "DBUS_SESSION_BUS_ADDRESS",
			"-E", "XDG_RUNTIME_DIR",
			"-E", "HYPRLAND_INSTANCE_SIGNATURE",
			applyPath, mode, item.key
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
		onActivated: function(item) {
			root.applyItem(item)
		}
		onClosed: root.closePicker()
	}
}

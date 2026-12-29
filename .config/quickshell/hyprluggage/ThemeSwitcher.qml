import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons

Item {
	id: root

	signal closed()

	property var themes: []
	property var items: []
	property string currentName: ""
	property string applyPath: ""
	property bool manifestReady: false
	readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || ((Quickshell.env("HOME") || "") + "/.local/state")
	readonly property string manifestFile: Quickshell.env("HYPRLUGGAGE_QS_MANIFEST") || (stateHome + "/hyprluggage/quickshell-themes.json")

	function mapItems() {
		var next = []
		for (var i = 0; i < themes.length; i++) {
			var theme = themes[i] || {}
			next.push({
				key: theme.name || "",
				label: theme.label || theme.name || "",
				image: theme.preview || "",
				current: theme.name === currentName,
				background: theme.background || "",
				swatches: theme.swatches || [],
				data: theme
			})
		}
		items = next
	}

	function parseManifest(raw) {
		var data
		try {
			data = JSON.parse(raw)
		} catch (e) {
			themes = []
			items = []
			manifestReady = true
			return
		}
		currentName = (data && typeof data.current === "string") ? data.current : ""
		applyPath = (data && typeof data.apply === "string") ? data.apply : ""
		themes = (data && Array.isArray(data.themes)) ? data.themes : []
		mapItems()
		manifestReady = true
	}

	function closeSwitcher() {
		closed()
	}

	function applyItem(item) {
		if (!item)
			return
		if (item.key === currentName) {
			closeSwitcher()
			return
		}
		if (!applyPath) {
			closeSwitcher()
			return
		}
		applyProc.command = [
			"systemd-run", "--user", "--quiet", "--collect",
			"-E", "WAYLAND_DISPLAY",
			"-E", "DISPLAY",
			"-E", "DBUS_SESSION_BUS_ADDRESS",
			"-E", "XDG_RUNTIME_DIR",
			"-E", "HYPRLAND_INSTANCE_SIGNATURE",
			applyPath, "switch", item.key
		]
		applyProc.startDetached()
		closeSwitcher()
	}

	FileView {
		id: manifestFileView
		path: root.manifestFile
		watchChanges: false
		printErrors: false
		onLoaded: root.parseManifest(text())
		onLoadFailed: function(error) {
			if (error !== FileViewError.FileNotFound)
				console.warn("ThemeSwitcher: could not read", path, FileViewError.toString(error))
			root.themes = []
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
		showSwatches: true
		emptyText: "No themes"
		onActivated: function(item) {
			root.applyItem(item)
		}
		onClosed: root.closeSwitcher()
	}
}

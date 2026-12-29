pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Theme colors for Quickshell panels. Reads the bridge file written by
// install/themes/hooks/70-quickshell.sh. Missing or invalid values keep the
// Tokyo Night defaults below.
//
// Named ThemeColors because a singleton called Color collides with QML's
// built-in color type and never receives these properties.
//
// The hook replaces the file with mv -f. A short-lived switcher reads colors
// at startup, so a missed rename watch only matters if the theme changes
// while the overlay is open. Revisit if a long-running shell is added.
Singleton {
	id: root

	property string stateHome: ""
	property string colorsPath: ""

	function resolvePaths() {
		var home = Quickshell.env("HOME") || ""
		stateHome = Quickshell.env("XDG_STATE_HOME") || (home + "/.local/state")
		colorsPath = stateHome + "/hyprluggage/quickshell-colors.json"
	}

	Component.onCompleted: resolvePaths()

	readonly property string defaultBackground: "#1a1b26"
	readonly property string defaultForeground: "#c0caf5"
	readonly property string defaultAccent: "#7aa2f7"
	readonly property string defaultSurface: "#24283b"
	readonly property string defaultMuted: "#565f89"

	property color background: defaultBackground
	property color foreground: defaultForeground
	property color accent: defaultAccent
	property color surface: defaultSurface
	property color muted: defaultMuted
	property var colors: []
	property string theme: ""

	function isHex(value) {
		return typeof value === "string" && /^#[0-9a-fA-F]{6}$/.test(value)
	}

	function resetDefaults() {
		background = defaultBackground
		foreground = defaultForeground
		accent = defaultAccent
		surface = defaultSurface
		muted = defaultMuted
		colors = []
		theme = ""
	}

	function parse(raw) {
		var data
		try {
			data = JSON.parse(raw)
		} catch (e) {
			resetDefaults()
			return
		}
		if (!data || typeof data !== "object") {
			resetDefaults()
			return
		}
		background = isHex(data.background) ? data.background : defaultBackground
		foreground = isHex(data.foreground) ? data.foreground : defaultForeground
		accent = isHex(data.accent) ? data.accent : defaultAccent
		surface = isHex(data.surface) ? data.surface : defaultSurface
		muted = isHex(data.muted) ? data.muted : defaultMuted
		theme = typeof data.theme === "string" ? data.theme : ""
		var next = []
		if (Array.isArray(data.colors)) {
			for (var i = 0; i < data.colors.length; i++) {
				if (isHex(data.colors[i]))
					next.push(data.colors[i])
			}
		}
		colors = next
	}

	// Singleton has no default property, so the reader has to be a named property.
	property FileView colorsFile: FileView {
		path: root.colorsPath
		watchChanges: true
		printErrors: false
		onLoaded: root.parse(text())
		onFileChanged: reload()
		onLoadFailed: function(error) {
			if (error !== FileViewError.FileNotFound)
				console.warn("ThemeColors: could not read", path, FileViewError.toString(error))
			root.resetDefaults()
		}
		onPathChanged: {
			if (path)
				reload()
		}
	}
}

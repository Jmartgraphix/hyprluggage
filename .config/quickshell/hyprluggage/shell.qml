import QtQuick
import Quickshell

// On-demand hyprluggage shell. More panels can be added here later.
// Launch with `hypr-qs-theme`; nothing autostarts this config.
ShellRoot {
	id: shell

	readonly property string mode: Quickshell.env("HYPRLUGGAGE_QS_MODE") || "theme"

	Loader {
		active: true
		sourceComponent: shell.mode === "theme" ? themeComponent : wallpaperComponent
	}

	Component {
		id: themeComponent
		ThemeSwitcher {}
	}

	Component {
		id: wallpaperComponent
		WallpaperPicker {}
	}
}

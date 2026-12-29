import QtQuick
import Quickshell

// hyprluggage Quickshell. The resident unit sets HYPRLUGGAGE_QS_MODE=resident.
// hypr-qs-theme still starts this on demand with theme or wallpaper.
ShellRoot {
	id: shell

	readonly property string mode: Quickshell.env("HYPRLUGGAGE_QS_MODE") || "theme"
	readonly property bool resident: mode === "resident"

	Loader {
		active: true
		sourceComponent: shell.resident ? hostComponent : (shell.mode === "theme" ? themeComponent : wallpaperComponent)
	}

	Component { id: hostComponent; ShellHost {} }
	Component {
		id: themeComponent
		ThemeSwitcher { onClosed: Qt.quit() }
	}
	Component {
		id: wallpaperComponent
		WallpaperPicker { onClosed: Qt.quit() }
	}
}
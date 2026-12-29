import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons

Item {
	id: host

	// Name of the open panel, or "".
	property string activePanel: ""
	readonly property var panels: ({ theme: themeComponent, wallpaper: wallpaperComponent })

	readonly property string socketPath: (Quickshell.env("XDG_RUNTIME_DIR") || "") + "/hyprluggage-shell.sock"

	function summon(name) {
		if (!(name in panels))
			return false
		ThemeColors.reloadColors()
		activePanel = name
		if (panelLoader.status === Loader.Error) {
			hide()
			return false
		}
		return true
	}
	function hide() {
		activePanel = ""
	}
	function toggle(name) {
		if (!(name in panels))
			return false
		if (activePanel === name)
			hide()
		else
			summon(name)
		return true
	}

	Component.onCompleted: ThemeColors.reloadColors()

	IpcHandler {
		id: ipc
		target: "shell"

		function ping(): string { return "ok" }
		function active(): string { return host.activePanel }
		function summon(name: string): string { return host.summon(name) ? "ok" : "unknown" }
		function toggle(name: string): string { return host.toggle(name) ? "ok" : "unknown" }
		function hide(): void { host.hide() }
		function applyColors(json: string): string { return ThemeColors.applyColors(json) ? "ok" : "invalid" }
		function reloadColors(): string { ThemeColors.reloadColors(); return "ok" }
		function colors(): string { return ThemeColors.theme }
	}

	readonly property var socketMethods: ({
		ping: 0, active: 0, summon: 1, toggle: 1, hide: 0,
		applyColors: 1, reloadColors: 0, colors: 0
	})

	SocketServer {
		active: host.socketPath.charAt(0) === "/"
		path: host.socketPath
		handler: Socket {
			id: connection
			parser: SplitParser {
				splitMarker: "\u001e"
				onRead: function(data) {
					var fields = String(data).split("\u001f")
					var method = fields[1]
					var args = fields.slice(2)
					if (fields[0] !== "shell" || !Object.prototype.hasOwnProperty.call(host.socketMethods, method) || host.socketMethods[method] !== args.length) {
						connection.write("SKIP\u001e")
					} else {
						var out = ""
						try {
							var result = ipc[method].apply(ipc, args)
							out = result === undefined ? "" : String(result)
						} catch (e) {
							console.warn("hypr-shell", method, e)
						}
						connection.write("OK\u001f" + out + "\u001e")
					}
					connection.flush()
					connection.connected = false
				}
			}
		}
	}

	Loader {
		id: panelLoader
		active: host.activePanel !== ""
		sourceComponent: host.activePanel !== "" ? host.panels[host.activePanel] : null
		onStatusChanged: {
			if (status === Loader.Error) {
				console.warn("panel failed to load:", host.activePanel)
				host.hide()
			}
		}
	}

	Component { id: themeComponent; ThemeSwitcher { onClosed: host.hide() } }
	Component { id: wallpaperComponent; WallpaperPicker { onClosed: host.hide() } }
}
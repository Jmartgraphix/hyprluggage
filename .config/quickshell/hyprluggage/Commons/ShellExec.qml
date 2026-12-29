pragma Singleton
import QtQuick
import Quickshell

// Launch processes from the shell without leaking shell-only settings.
Singleton {
	readonly property var childEnv: ({
		MALLOC_CONF: null,
		HYPRLUGGAGE_QS_MODE: null,
		QS_DISABLE_FILE_WATCHER: null,
		QS_NO_RELOAD_POPUP: null,
		QS_DISABLE_CRASH_HANDLER: null,
		QS_DROP_EXPENSIVE_FONTS: null
	})

	function run(argv) {
		Quickshell.execDetached({ command: argv, environment: childEnv })
	}

	// Runs outside the shell's cgroup, so a shell restart does not kill it.
	function runDetachedUnit(argv) {
		Quickshell.execDetached([
			"systemd-run", "--user", "--quiet", "--collect",
			"-E", "WAYLAND_DISPLAY",
			"-E", "DISPLAY",
			"-E", "DBUS_SESSION_BUS_ADDRESS",
			"-E", "XDG_RUNTIME_DIR",
			"-E", "HYPRLAND_INSTANCE_SIGNATURE"
		].concat(argv))
	}
}
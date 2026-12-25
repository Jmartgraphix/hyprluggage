import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Commons

Item {
	id: root

	property var themes: []
	property var matchIndices: []
	property int selectedThemeIndex: 0
	property string currentName: ""
	property string applyPath: ""
	property string filterText: ""
	property bool manifestReady: false
	readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || ((Quickshell.env("HOME") || "") + "/.local/state")
	readonly property string manifestFile: Quickshell.env("HYPRLUGGAGE_QS_MANIFEST") || (stateHome + "/hyprluggage/quickshell-themes.json")

	readonly property int selectedMatchIndex: matchIndices.indexOf(selectedThemeIndex)
	readonly property var selectedTheme: (selectedThemeIndex >= 0 && selectedThemeIndex < themes.length) ? themes[selectedThemeIndex] : null

	function isHex(value) {
		return typeof value === "string" && /^#[0-9a-fA-F]{6}$/.test(value)
	}

	function themeColor(theme, key, fallback) {
		if (theme && isHex(theme[key]))
			return theme[key]
		return fallback || "#1a1b26"
	}

	function previewUrl(path) {
		if (!path)
			return ""
		var parts = String(path).split("/")
		for (var i = 0; i < parts.length; i++)
			parts[i] = encodeURIComponent(parts[i])
		return "file://" + parts.join("/")
	}

	function focusedScreen() {
		var monitor = Hyprland.focusedMonitor
		if (!monitor || !monitor.name)
			return null
		var screens = Quickshell.screens
		for (var i = 0; i < screens.length; i++) {
			if (screens[i].name === monitor.name)
				return screens[i]
		}
		return null
	}

	function rebuildMatches() {
		var q = filterText.toLowerCase()
		var next = []
		for (var i = 0; i < themes.length; i++) {
			var t = themes[i] || {}
			var name = String(t.name || "").toLowerCase()
			var label = String(t.label || "").toLowerCase()
			if (!q || name.indexOf(q) !== -1 || label.indexOf(q) !== -1)
				next.push(i)
		}
		matchIndices = next
		if (next.length === 0)
			return
		if (next.indexOf(selectedThemeIndex) === -1)
			selectedThemeIndex = next[0]
	}

	function selectCurrent() {
		var i
		for (i = 0; i < themes.length; i++) {
			if (themes[i] && themes[i].name === currentName) {
				selectedThemeIndex = i
				return
			}
		}
		selectedThemeIndex = 0
	}

	function parseManifest(raw) {
		var data
		try {
			data = JSON.parse(raw)
		} catch (e) {
			themes = []
			matchIndices = []
			manifestReady = true
			return
		}
		currentName = (data && typeof data.current === "string") ? data.current : ""
		applyPath = (data && typeof data.apply === "string") ? data.apply : ""
		themes = (data && Array.isArray(data.themes)) ? data.themes : []
		selectCurrent()
		rebuildMatches()
		manifestReady = true
		Qt.callLater(function() {
			carousel.forceActiveFocus()
		})
	}

	function move(delta) {
		if (matchIndices.length === 0)
			return
		var pos = selectedMatchIndex
		if (pos < 0)
			pos = 0
		pos = (pos + delta) % matchIndices.length
		if (pos < 0)
			pos += matchIndices.length
		selectedThemeIndex = matchIndices[pos]
	}

	function setFilter(next) {
		filterText = next
		rebuildMatches()
	}

	function closeSwitcher() {
		Qt.quit()
	}

	function applySelected() {
		if (!selectedTheme)
			return
		if (selectedTheme.name === currentName) {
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
			applyPath, "switch", selectedTheme.name
		]
		applyProc.startDetached()
		closeSwitcher()
	}

	function isFilterChar(text) {
		return typeof text === "string" && text.length === 1 && text.charCodeAt(0) >= 32 && text.charCodeAt(0) !== 127
	}

	FileView {
		id: manifestFileView
		path: root.manifestFile
		watchChanges: false
		printErrors: true
		onLoaded: root.parseManifest(text())
		onLoadFailed: {
			root.themes = []
			root.matchIndices = []
			root.manifestReady = true
		}
	}

	Process {
		id: applyProc
	}

	PanelWindow {
		id: panel
		anchors.left: true
		anchors.right: true
		anchors.top: true
		anchors.bottom: true
		color: "transparent"
		surfaceFormat.opaque: false
		exclusionMode: ExclusionMode.Ignore
		WlrLayershell.layer: WlrLayer.Overlay
		WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
		WlrLayershell.namespace: "hyprluggage-qs-theme"

		readonly property real cardWidth: Math.min(640, Math.max(280, width - 240))
		readonly property real cardHeight: Math.round(cardWidth * 360 / 640)
		readonly property real sliceWidth: Math.min(90, Math.max(48, Math.round(width / 22)))
		readonly property real sliceGap: 12

		Component.onCompleted: {
			var focused = root.focusedScreen()
			if (focused)
				panel.screen = focused
		}

		Rectangle {
			anchors.fill: parent
			color: ThemeColors.background || "#1a1b26"
			opacity: 0.72
		}

		MouseArea {
			anchors.fill: parent
			onClicked: root.closeSwitcher()
		}

		Item {
			id: stage
			anchors.fill: parent
			anchors.margins: 32

			MouseArea {
				anchors.fill: parent
				onClicked: {}
			}

			Item {
				id: carousel
				anchors.horizontalCenter: parent.horizontalCenter
				anchors.verticalCenter: parent.verticalCenter
				anchors.verticalCenterOffset: -36
				width: parent.width
				height: panel.cardHeight + 56
				focus: true
				Keys.priority: Keys.BeforeItem
				Keys.onPressed: function(event) {
					if (event.key === Qt.Key_Escape) {
						if (root.filterText)
							root.setFilter("")
						else
							root.closeSwitcher()
						event.accepted = true
					} else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
						root.applySelected()
						event.accepted = true
					} else if (event.key === Qt.Key_Left || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier)) || event.key === Qt.Key_Backtab || (event.key === Qt.Key_H && root.filterText.length === 0 && event.modifiers === Qt.NoModifier)) {
						root.move(-1)
						event.accepted = true
					} else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab || (event.key === Qt.Key_L && root.filterText.length === 0 && event.modifiers === Qt.NoModifier)) {
						root.move(1)
						event.accepted = true
					} else if (event.key === Qt.Key_Backspace) {
						if (root.filterText)
							root.setFilter(root.filterText.slice(0, -1))
						event.accepted = true
					} else if ((event.modifiers === Qt.NoModifier || event.modifiers === Qt.ShiftModifier) && root.isFilterChar(event.text)) {
						root.setFilter(root.filterText + event.text)
						event.accepted = true
					}
				}

				Component.onCompleted: forceActiveFocus()

				Repeater {
					model: root.matchIndices.length

					delegate: Item {
						id: card
						required property int index

						readonly property int themeIndex: root.matchIndices[index]
						readonly property var themeData: root.themes[themeIndex] || ({})
						readonly property bool selected: themeIndex === root.selectedThemeIndex
						readonly property int relative: index - root.selectedMatchIndex
						readonly property string previewPath: themeData.preview || ""
						property bool previewFailed: previewPath.length === 0

						width: selected ? panel.cardWidth : panel.sliceWidth
						height: selected ? panel.cardHeight : Math.round(panel.cardHeight * 0.92)
						y: selected ? 0 : (panel.cardHeight - height) / 2
						z: selected ? 20 : 10 - Math.min(Math.abs(relative), 8)
						visible: Math.abs(relative) <= 8

						x: {
							var center = carousel.width / 2
							if (selected)
								return center - width / 2
							if (relative < 0)
								return center - panel.cardWidth / 2 + relative * (panel.sliceWidth + panel.sliceGap)
							return center + panel.cardWidth / 2 + panel.sliceGap + (relative - 1) * (panel.sliceWidth + panel.sliceGap)
						}

						Behavior on width {
							NumberAnimation {
								duration: 160
								easing.type: Easing.OutCubic
							}
						}
						Behavior on height {
							NumberAnimation {
								duration: 160
								easing.type: Easing.OutCubic
							}
						}
						Behavior on x {
							NumberAnimation {
								duration: 160
								easing.type: Easing.OutCubic
							}
						}

						ClippingRectangle {
							id: cardFrame
							anchors.fill: parent
							radius: 10
							color: root.themeColor(card.themeData, "background", ThemeColors.background || "#1a1b26")
							border.width: card.selected ? 3 : 1
							border.color: card.selected ? (ThemeColors.accent || "#7aa2f7") : (ThemeColors.muted || "#565f89")

							Item {
								id: cardContent
								anchors.fill: parent

								Image {
									id: preview
									anchors.fill: parent
									anchors.bottomMargin: 18
									visible: !card.previewFailed
									fillMode: Image.PreserveAspectCrop
									asynchronous: true
									cache: true
									source: root.previewUrl(card.previewPath)
									sourceSize: Qt.size(Math.max(1, Math.round(card.width)), Math.max(1, Math.round(card.height)))
									onStatusChanged: {
										if (status === Image.Error)
											card.previewFailed = true
										else if (status === Image.Ready)
											card.previewFailed = false
									}
								}

								Column {
									anchors.centerIn: parent
									visible: card.previewFailed
									spacing: 10
									Repeater {
										model: 2
										delegate: Row {
											required property int index
											anchors.horizontalCenter: parent.horizontalCenter
											spacing: 6
											Repeater {
												model: 4
												delegate: Rectangle {
													required property int index
													readonly property int swatchIndex: parent.index * 4 + index
													width: card.selected ? 28 : 10
													height: width
													radius: 4
													color: {
														var sw = card.themeData.swatches
														if (sw && swatchIndex < sw.length && root.isHex(sw[swatchIndex]))
															return sw[swatchIndex]
														return ThemeColors.muted
													}
												}
											}
										}
									}
								}

								Rectangle {
									anchors.left: parent.left
									anchors.right: parent.right
									anchors.bottom: parent.bottom
									height: 18
									color: root.themeColor(card.themeData, "background", ThemeColors.surface || "#24283b")

									Row {
										anchors.fill: parent
										anchors.margins: 3
										spacing: 3
										Repeater {
											model: (card.themeData.swatches && card.themeData.swatches.length) ? card.themeData.swatches.length : 0
											delegate: Rectangle {
												required property int index
												width: Math.max(4, (parent.width - (parent.spacing * Math.max(0, parent.children.length - 1))) / Math.max(1, card.themeData.swatches.length))
												height: parent.height
												radius: 2
												color: root.isHex(card.themeData.swatches[index]) ? card.themeData.swatches[index] : ThemeColors.muted
											}
										}
									}
								}

								Rectangle {
									visible: !card.selected
									anchors.fill: parent
									color: ThemeColors.background || "#1a1b26"
									opacity: 0.42
								}

								Rectangle {
									visible: card.themeData.name === root.currentName
									anchors.top: parent.top
									anchors.right: parent.right
									anchors.margins: 10
									height: 22
									width: activeLabel.implicitWidth + 16
									radius: 11
									color: ThemeColors.accent || "#7aa2f7"

									Text {
										id: activeLabel
										anchors.centerIn: parent
										text: "Active"
										color: ThemeColors.background || "#1a1b26"
										font.pixelSize: 11
										font.bold: true
									}
								}
							}
						}

						MouseArea {
							anchors.fill: parent
							onClicked: {
								if (card.selected)
									root.applySelected()
								else
									root.selectedThemeIndex = card.themeIndex
							}
						}
					}
				}
			}

			Text {
				id: themeLabel
				anchors.horizontalCenter: parent.horizontalCenter
				anchors.top: carousel.bottom
				anchors.topMargin: 18
				width: parent.width
				horizontalAlignment: Text.AlignHCenter
				elide: Text.ElideRight
				color: ThemeColors.foreground || "#c0caf5"
				font.pixelSize: 32
				font.bold: true
				text: {
					if (!root.manifestReady)
						return ""
					if (root.themes.length === 0)
						return "No themes"
					if (root.matchIndices.length === 0)
						return "No matches"
					return root.selectedTheme ? (root.selectedTheme.label || root.selectedTheme.name) : ""
				}
			}

			Text {
				anchors.horizontalCenter: parent.horizontalCenter
				anchors.top: themeLabel.bottom
				anchors.topMargin: 8
				visible: root.filterText.length > 0
				color: ThemeColors.accent || "#7aa2f7"
				font.pixelSize: 18
				text: root.filterText
			}

			Text {
				anchors.horizontalCenter: parent.horizontalCenter
				anchors.bottom: parent.bottom
				anchors.bottomMargin: 8
				color: ThemeColors.muted || "#565f89"
				font.pixelSize: 13
				text: "Left/Right move | type to filter | Enter apply | Esc close"
			}
		}
	}
}

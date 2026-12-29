import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Commons

Item {
	id: root

	property var items: []
	property bool ready: false
	property bool showSwatches: true
	property string hintText: "Left/Right move | type to filter | Enter apply | Esc close"
	property string emptyText: "No themes"
	property string noMatchText: "No matches"
	property string badgeText: ""

	property var matchIndices: []
	property int selectedIndex: 0
	property string filterText: ""

	signal activated(var item)
	signal closed()

	readonly property int selectedMatchIndex: matchIndices.indexOf(selectedIndex)
	readonly property var selectedItem: (selectedIndex >= 0 && selectedIndex < items.length) ? items[selectedIndex] : null

	function isHex(value) {
		return typeof value === "string" && /^#[0-9a-fA-F]{6}$/.test(value)
	}

	function itemColor(item, key, fallback) {
		if (item && isHex(item[key]))
			return item[key]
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
		for (var i = 0; i < items.length; i++) {
			var item = items[i] || {}
			var key = String(item.key || "")
			var base = key.substring(key.lastIndexOf("/") + 1).toLowerCase()
			var label = String(item.label || "").toLowerCase()
			if (!q || label.indexOf(q) !== -1 || base.indexOf(q) !== -1)
				next.push(i)
		}
		matchIndices = next
		if (next.length === 0)
			return
		if (next.indexOf(selectedIndex) === -1)
			selectedIndex = next[0]
	}

	function selectCurrent() {
		var i
		for (i = 0; i < items.length; i++) {
			if (items[i] && items[i].current) {
				selectedIndex = i
				return
			}
		}
		selectedIndex = 0
	}

	function syncItems() {
		selectCurrent()
		rebuildMatches()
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
		selectedIndex = matchIndices[pos]
	}

	function setFilter(next) {
		filterText = next
		rebuildMatches()
	}

	function activateSelected() {
		if (selectedItem)
			root.activated(selectedItem)
	}

	function isFilterChar(text) {
		return typeof text === "string" && text.length === 1 && text.charCodeAt(0) >= 32 && text.charCodeAt(0) !== 127
	}

	function itemSection(item) {
		if (!item)
			return ""
		if (typeof item.section === "string" && item.section)
			return item.section
		if (item.data && typeof item.data.section === "string")
			return item.data.section
		return ""
	}

	function distinctSectionCount() {
		var seen = {}
		var count = 0
		var i
		var section
		for (i = 0; i < items.length; i++) {
			section = itemSection(items[i])
			if (section && !seen[section]) {
				seen[section] = true
				count++
			}
		}
		return count
	}

	onItemsChanged: syncItems()
	onReadyChanged: {
		if (ready)
			syncItems()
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
			onClicked: root.closed()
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
							root.closed()
						event.accepted = true
					} else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
						root.activateSelected()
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

						readonly property int itemIndex: root.matchIndices[index]
						readonly property var itemData: root.items[itemIndex] || ({})
						readonly property bool selected: itemIndex === root.selectedIndex
						readonly property int relative: index - root.selectedMatchIndex
						readonly property bool near: Math.abs(relative) <= 8
						readonly property string previewPath: itemData.image || ""
						property bool previewFailed: previewPath.length === 0

						width: selected ? panel.cardWidth : panel.sliceWidth
						height: selected ? panel.cardHeight : Math.round(panel.cardHeight * 0.92)
						y: selected ? 0 : (panel.cardHeight - height) / 2
						z: selected ? 20 : 10 - Math.min(Math.abs(relative), 8)
						visible: near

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
							color: root.itemColor(card.itemData, "background", ThemeColors.background || "#1a1b26")
							border.width: card.selected ? 3 : 1
							border.color: card.selected ? (ThemeColors.accent || "#7aa2f7") : (ThemeColors.muted || "#565f89")

							Item {
								id: cardContent
								anchors.fill: parent

								Image {
									id: preview
									anchors.fill: parent
									anchors.bottomMargin: root.showSwatches ? 18 : 0
									visible: !card.previewFailed
									fillMode: Image.PreserveAspectCrop
									asynchronous: true
									cache: true
									// Only the visible window loads images. A full wallpaper
									// folder can hold hundreds of originals.
									source: card.near ? root.previewUrl(card.previewPath) : ""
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
									visible: root.showSwatches && card.previewFailed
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
														var sw = card.itemData.swatches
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
									visible: root.showSwatches
									anchors.left: parent.left
									anchors.right: parent.right
									anchors.bottom: parent.bottom
									height: 18
									color: root.itemColor(card.itemData, "background", ThemeColors.surface || "#24283b")

									Row {
										anchors.fill: parent
										anchors.margins: 3
										spacing: 3
										Repeater {
											model: (card.itemData.swatches && card.itemData.swatches.length) ? card.itemData.swatches.length : 0
											delegate: Rectangle {
												required property int index
												width: Math.max(4, (parent.width - (parent.spacing * Math.max(0, parent.children.length - 1))) / Math.max(1, card.itemData.swatches.length))
												height: parent.height
												radius: 2
												color: root.isHex(card.itemData.swatches[index]) ? card.itemData.swatches[index] : ThemeColors.muted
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
									visible: card.itemData.current === true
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
									root.activateSelected()
								else
									root.selectedIndex = card.itemIndex
							}
						}
					}
				}
			}

			Rectangle {
				id: effectBadge
				visible: root.badgeText.length > 0
				anchors.horizontalCenter: parent.horizontalCenter
				anchors.bottom: itemLabel.top
				anchors.bottomMargin: root.distinctSectionCount() > 1 && root.itemSection(root.selectedItem) ? 28 : 10
				height: 22
				width: effectBadgeLabel.implicitWidth + 16
				radius: 11
				color: ThemeColors.accent || "#7aa2f7"

				Text {
					id: effectBadgeLabel
					anchors.centerIn: parent
					text: root.badgeText
					color: ThemeColors.background || "#1a1b26"
					font.pixelSize: 11
					font.bold: true
				}
			}

			Text {
				id: sectionLabel
				visible: root.distinctSectionCount() > 1 && root.itemSection(root.selectedItem).length > 0
				anchors.horizontalCenter: parent.horizontalCenter
				anchors.bottom: itemLabel.top
				anchors.bottomMargin: 6
				color: ThemeColors.muted || "#565f89"
				font.pixelSize: 14
				text: root.itemSection(root.selectedItem)
			}

			Text {
				id: itemLabel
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
					if (!root.ready)
						return ""
					if (root.items.length === 0)
						return root.emptyText
					if (root.matchIndices.length === 0)
						return root.noMatchText
					return root.selectedItem ? (root.selectedItem.label || root.selectedItem.key) : ""
				}
			}

			Text {
				anchors.horizontalCenter: parent.horizontalCenter
				anchors.top: itemLabel.bottom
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
				text: root.hintText
			}
		}
	}
}

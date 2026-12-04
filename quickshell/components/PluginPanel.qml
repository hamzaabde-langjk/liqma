import QtQuick
import Quickshell
import Quickshell.Wayland
import qs as Shell

// Our own liquid panel for a plugin pinned in the left dock.
// Plugins with a native page (Wi-Fi) get their real controls, every other plugin gets
// a details page (state, enable / disable, pin, open the original Omarchy panel).
Scope {
    id: root

    property var store
    property var plugin: null
    property bool opened: false
    property bool editing: false          // a text field has focus: do not auto-close
    property real anchorY: 300
    property real userW: 0                // size chosen by dragging the corner (0 = automatic)
    property real userH: 0
    property real fixedTop: -1            // top edge is frozen while / after resizing

    property real appear: opened ? 1.0 : 0.0
    Behavior on appear { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }

    readonly property real cardW: 410
    readonly property real sh: Quickshell.screens.length > 0 ? Quickshell.screens[0].height : 1080
    readonly property real autoTop: Math.max(Shell.ZSettings.topInset + 8, Math.min(root.anchorY - 40, root.sh - Shell.ZSettings.bottomInset - win.implicitHeight - 16))
    // always the freshest copy of the plugin (state changes after enable / disable)
    readonly property var live: plugin && store ? (store.byId(plugin.id) || plugin) : plugin

    function contentFor(id) {
        if (id === "omarchy.network") return "WifiContent.qml"
        if (id === "omarchy.bluetooth") return "BluetoothContent.qml"
        if (id === "omarchy.monitor") return "DisplayContent.qml"
        return "GenericContent.qml"
    }

    function toggleFor(p, y) {
        if (opened && plugin && plugin.id === p.id) {
            close()
        } else {
            plugin = p
            anchorY = y
            userW = 0
            userH = 0
            fixedTop = -1
            editing = false
            leaveTimer.stop()
            opened = true
        }
    }

    function close() {
        opened = false
        editing = false
    }

    Timer {
        id: leaveTimer
        interval: 3000
        onTriggered: if (root.opened && !root.editing && Shell.ZSettings.panelAutoClose) root.close()
    }

    PanelWindow {
        id: win
        visible: root.appear > 0.01
        anchors {
            left: true
            top: true
        }
        margins {
            left: 124
            top: root.fixedTop >= 0 ? root.fixedTop : root.autoTop
        }
        implicitWidth: root.userW > 0 ? root.userW : root.cardW
        implicitHeight: root.userH > 0 ? root.userH : Math.min(680, 96 + (loader.item ? loader.item.implicitHeight : 80) + 22)
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "zephyr-ui"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        Item {
            id: card
            anchors.fill: parent
            opacity: root.appear
            scale: 0.94 + 0.06 * root.appear
            transformOrigin: Item.Left

            HoverHandler {
                onHoveredChanged: {
                    if (hovered) leaveTimer.stop()
                    else if (root.opened) leaveTimer.restart()
                }
            }

            Shortcut {
                sequence: "Escape"
                enabled: root.opened
                onActivated: root.close()
            }

            LiquidCard {
                anchors.fill: parent
                radius: 18
            }

            // ---------- header ----------
            Rectangle {
                x: 22
                y: 22
                width: 46
                height: 46
                radius: 23
                color: "#3358b8ff"
                border.width: 1
                border.color: "#aaf2fbff"
                Text {
                    anchors.centerIn: parent
                    text: root.live ? root.live.initials : ""
                    color: "#f2fbff"
                    font.pixelSize: 15
                    font.bold: true
                    font.family: "monospace"
                }
            }

            Text {
                x: 82
                y: 22
                width: parent.width - 82 - 150
                elide: Text.ElideRight
                text: loader.item && loader.item.headerTitle ? loader.item.headerTitle : (root.live ? root.live.name : "")
                color: "#f2fbff"
                font.pixelSize: 17
                font.bold: true
                font.family: "monospace"
            }
            Text {
                x: 82
                y: 47
                width: parent.width - 82 - 150
                elide: Text.ElideRight
                text: loader.item && loader.item.headerSub ? loader.item.headerSub : (root.live ? root.live.kinds.toUpperCase() : "")
                color: "#bfe6fa"
                font.pixelSize: 10
                font.letterSpacing: 2
                font.family: "monospace"
            }

            WaterToggle {
                x: card.width - 22 - 56
                y: 30
                width: 56
                height: 28
                compact: true
                glyph: "CLOSE"
                active: root.opened
                onClicked: root.close()
            }
            WaterToggle {
                x: card.width - 22 - 56 - 8 - 56
                y: 30
                width: 56
                height: 28
                compact: true
                glyph: "ORIG"
                visible: root.live && root.store && root.store.hasPanel(root.live)
                active: root.opened
                onClicked: root.store.openPanel(root.live.id)
            }

            Rectangle {
                x: 22
                y: 82
                width: parent.width - 44
                height: 1
                color: "#33d8f2ff"
            }

            // ---------- content ----------
            Flickable {
                id: flick
                x: 22
                y: 96
                width: parent.width - 44
                height: parent.height - 96 - 18
                contentWidth: width
                contentHeight: loader.item ? loader.item.implicitHeight : 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Loader {
                    id: loader
                    width: flick.width
                    source: root.contentFor(root.live ? root.live.id : "")
                }
            }

            MouseArea {
                id: grip
                x: card.width - 28
                y: card.height - 28
                width: 28
                height: 28
                z: 50
                cursorShape: Qt.SizeFDiagCursor
                property real grabX: 0
                property real grabY: 0
                onPressedChanged: root.editing = pressed          // no auto-close while resizing
                onPressed: mouse => {
                    var p = mapToItem(null, mouse.x, mouse.y)
                    grabX = p.x
                    grabY = p.y
                    root.fixedTop = root.fixedTop >= 0 ? root.fixedTop : root.autoTop      // keep the top edge where it is
                    if (root.userW <= 0) root.userW = win.implicitWidth
                    if (root.userH <= 0) root.userH = win.implicitHeight
                }
                onPositionChanged: mouse => {
                    if (!pressed) return
                    var p = mapToItem(null, mouse.x, mouse.y)
                    root.userW = Math.max(320, Math.min(root.userW + (p.x - grabX), 1000))
                    root.userH = Math.max(240, Math.min(root.userH + (p.y - grabY), root.sh - root.fixedTop - 20))
                }
                Text {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 6
                    text: "◢"
                    color: "#aaf2fbff"
                    font.pixelSize: 12
                }
            }

            Binding { target: loader.item; property: "plugin"; value: root.live; when: loader.item !== null; restoreMode: Binding.RestoreNone }
            Binding { target: loader.item; property: "store"; value: root.store; when: loader.item !== null; restoreMode: Binding.RestoreNone }
            Binding { target: loader.item; property: "panel"; value: root; when: loader.item !== null; restoreMode: Binding.RestoreNone }
        }
    }
}

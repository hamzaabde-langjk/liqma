import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs as Shell

// Real system settings in a liquid window (opened from the dock's SET button).
// It behaves like a normal window: drag the title to move it, drag the right edge, the bottom edge or the
// corner to resize it, double-click the title (or press MAX) to maximize, Esc closes it.
Scope {
    id: root

    property var store
    property var switcher                 // the full-screen wallpaper / theme picker
    property bool opened: false
    property bool editing: false          // a text field has focus (used by the pages)
    property int cat: 0

    property real appear: opened ? 1.0 : 0.0
    Behavior on appear { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }

    readonly property var cats: [
        { t: "DISPLAY", s: "Screen, scale, light", src: "DisplayContent.qml" },
        { t: "SOUND", s: "Output, input, volume", src: "AudioContent.qml" },
        { t: "NETWORK", s: "Wi-Fi and DNS", src: "WifiContent.qml" },
        { t: "BLUETOOTH", s: "Devices", src: "BluetoothContent.qml" },
        { t: "POWER", s: "Battery, profile, session", src: "PowerContent.qml" },
        { t: "BAR", s: "Position, size, theme", src: "BarContent.qml" },
        { t: "THEME", s: "Themes and fonts", src: "ThemeContent.qml" },
        { t: "SWITCHER", s: "Wallpaper / theme pickers", src: "SwitcherContent.qml" },
        { t: "OMARCHY", s: "Toggles and idle", src: "OmarchyContent.qml" },
        { t: "PLUGIN STORE", s: "Browse and install", src: "StoreContent.qml" },
        { t: "LIQMA", s: "This shell", src: "ZephyrContent.qml" }
    ]

    // ---------- window geometry ----------
    readonly property real sw: Quickshell.screens.length > 0 ? Quickshell.screens[0].width : 1920
    readonly property real sh: Quickshell.screens.length > 0 ? Quickshell.screens[0].height : 1080
    readonly property real minW: 640
    readonly property real minH: 460

    property real winW: Math.min(Shell.ZSettings.settingsW, sw - 24)
    property real winH: Math.min(Shell.ZSettings.settingsH, sh - 24)
    property real winX: -1
    property real winY: -1
    property bool maximized: false
    property var saved: ({ x: 0, y: 0, w: 900, h: 720 })

    function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }

    function center() {
        winX = Math.max(0, (sw - winW) / 2)
        winY = Math.max(Shell.ZSettings.topInset, (sh - winH) / 2)
    }

    function toggleMax() {
        if (maximized) {
            winX = saved.x
            winY = saved.y
            winW = saved.w
            winH = saved.h
            maximized = false
        } else {
            saved = { x: winX, y: winY, w: winW, h: winH }
            winX = 0
            winY = Shell.ZSettings.topInset
            winW = sw
            winH = sh - Shell.ZSettings.topInset - Shell.ZSettings.bottomInset
            maximized = true
        }
    }

    // resize handles: [left, right, top, bottom]; edges are 8 px thick, corners 16 px
    readonly property var dirs: [
        [1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0], [0, 0, 0, 1],
        [1, 0, 1, 0], [0, 1, 1, 0], [1, 0, 0, 1], [0, 1, 0, 1]
    ]
    function isCorner(d) { return (d[0] || d[1]) && (d[2] || d[3]) }
    function hx(d, w) { return d[0] ? 0 : (d[1] ? w - (isCorner(d) ? 16 : 8) : 16) }
    function hy(d, h) { return d[2] ? 0 : (d[3] ? h - (isCorner(d) ? 16 : 8) : 16) }
    function hw(d, w) { return (d[0] || d[1]) ? (isCorner(d) ? 16 : 8) : Math.max(0, w - 32) }
    function hh(d, h) { return (d[2] || d[3]) ? (isCorner(d) ? 16 : 8) : Math.max(0, h - 32) }

    function persistPos() { }

    function persistSize() {
        if (maximized) return
        Shell.ZSettings.set("settingsW", Math.round(winW))
        Shell.ZSettings.set("settingsH", Math.round(winH))
    }

    onOpenedChanged: if (opened && winX < 0) center()

    function toggle() { opened = !opened }

    // close the settings and show the picker
    function openSwitcher(mode) {
        close()
        if (switcher) switcher.show(mode)
    }
    function close() { opened = false }

    Process { id: menuProc }

    PanelWindow {
        id: win
        visible: root.appear > 0.01
        // The layer-shell surface covers the whole screen and never moves or changes size. The "window" is
        // the card inside it, so dragging and resizing only change the card's x, y, width and height.
        // (Moving the surface itself made the pointer position jump, because it is measured from the
        // surface: that is what made the window run away in every direction.)
        anchors {
            left: true
            top: true
            right: true
            bottom: true
        }
        // only the card takes mouse input, the rest of the screen clicks through
        mask: Region { item: card }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "zephyr-ui"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        Item {
            id: card
            x: root.winX
            y: root.winY
            width: root.winW
            height: root.winH
            opacity: root.appear
            scale: 0.94 + 0.06 * root.appear

            Shortcut {
                sequence: "Escape"
                enabled: root.opened
                onActivated: root.close()
            }

            LiquidCard {
                anchors.fill: parent
                radius: root.maximized ? 0 : 22
            }

            // ---------- title bar: drag to move, double-click to maximize ----------
            MouseArea {
                id: dragArea
                x: 0
                y: 0
                width: card.width
                height: 78
                property real startPx: 0
                property real startPy: 0
                property real startX: 0
                property real startY: 0
                onPressed: mouse => {
                    var p = mapToItem(null, mouse.x, mouse.y)      // screen position, does not depend on the card
                    startPx = p.x
                    startPy = p.y
                    startX = root.winX
                    startY = root.winY
                }
                onPositionChanged: mouse => {
                    if (!pressed || root.maximized) return
                    var p = mapToItem(null, mouse.x, mouse.y)
                    root.winX = root.clamp(startX + (p.x - startPx), 120 - root.winW, root.sw - 120)
                    root.winY = root.clamp(startY + (p.y - startPy), 0, root.sh - 60)
                }
                onReleased: root.persistPos()
                onDoubleClicked: root.toggleMax()
            }

            Text {
                x: 28
                y: 26
                text: "SETTINGS"
                color: "#f2fbff"
                font.pixelSize: 18
                font.bold: true
                font.letterSpacing: 3
                font.family: "monospace"
            }
            Text {
                x: 28
                y: 52
                text: "SYSTEM"
                color: "#bfe6fa"
                font.pixelSize: 10
                font.letterSpacing: 2
                font.family: "monospace"
            }
            Text {
                x: 226
                y: 26
                width: Math.max(60, card.width - 226 - 190)
                elide: Text.ElideRight
                text: loader.item && loader.item.headerTitle ? loader.item.headerTitle : ""
                color: "#f2fbff"
                font.pixelSize: 18
                font.bold: true
                font.family: "monospace"
            }
            Text {
                x: 226
                y: 52
                width: Math.max(60, card.width - 226 - 190)
                elide: Text.ElideRight
                text: loader.item && loader.item.headerSub ? loader.item.headerSub : ""
                color: "#bfe6fa"
                font.pixelSize: 10
                font.letterSpacing: 2
                font.family: "monospace"
            }

            // window buttons
            WaterToggle {
                x: card.width - 28 - 70
                y: 30
                width: 70
                height: 30
                compact: true
                glyph: "CLOSE"
                active: root.opened
                onClicked: root.close()
            }
            WaterToggle {
                x: card.width - 28 - 70 - 8 - 70
                y: 30
                width: 70
                height: 30
                compact: true
                glyph: root.maximized ? "RESTORE" : "MAX"
                active: root.opened
                onClicked: root.toggleMax()
            }

            Rectangle {
                x: 28
                y: 82
                width: parent.width - 56
                height: 1
                color: "#33d8f2ff"
            }

            // ---------- categories (scroll when the window is small) ----------
            Flickable {
                x: 28
                y: 98
                width: 172
                height: Math.max(60, card.height - 98 - 22 - 56)
                contentWidth: width
                contentHeight: catCol.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: catCol
                    spacing: 8
                    Repeater {
                        model: root.cats
                        WaterToggle {
                            required property int index
                            required property var modelData
                            width: 172
                            height: 50
                            active: root.opened
                            label: modelData.t
                            sub: modelData.s
                            level: root.cat === index ? 1.0 : 0.0
                            onClicked: root.cat = index
                        }
                    }
                }
            }

            WaterToggle {
                x: 28
                y: card.height - 22 - 44
                width: 172
                height: 44
                compact: true
                glyph: "OMARCHY MENU"
                active: root.opened
                onClicked: {
                    menuProc.command = ["omarchy-shell", "shell", "toggle", "omarchy.menu"]
                    menuProc.running = true
                }
            }

            Rectangle {
                x: 214
                y: 98
                width: 1
                height: card.height - 98 - 22
                color: "#22d8f2ff"
            }

            // ---------- page ----------
            Flickable {
                id: flick
                x: 230
                y: 98
                width: card.width - 230 - 28
                height: card.height - 98 - 22
                contentWidth: width
                contentHeight: loader.item ? loader.item.implicitHeight : 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Loader {
                    id: loader
                    width: flick.width
                    source: root.cats[root.cat].src
                    onLoaded: root.syncView()
                }
            }

            // pages that want the whole height (the plugin store) get it here
            Connections {
                target: flick
                function onHeightChanged() { root.syncView() }
            }

            Binding { target: loader.item; property: "store"; value: root.store; when: loader.item !== null; restoreMode: Binding.RestoreNone }
            Binding { target: loader.item; property: "panel"; value: root; when: loader.item !== null; restoreMode: Binding.RestoreNone }

            // ---------- resize from any edge or corner, like a normal window ----------
            Repeater {
                model: 8
                MouseArea {
                    id: handle
                    required property int index
                    // [left, right, top, bottom]
                    readonly property var d: root.dirs[index]
                    readonly property bool corner: (d[0] || d[1]) && (d[2] || d[3])
                    visible: !root.maximized
                    x: root.hx(d, card.width)
                    y: root.hy(d, card.height)
                    width: root.hw(d, card.width)
                    height: root.hh(d, card.height)
                    cursorShape: corner ? ((d[0] && d[2]) || (d[1] && d[3]) ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor)
                                        : (d[0] || d[1] ? Qt.SizeHorCursor : Qt.SizeVerCursor)
                    property real startPx: 0
                    property real startPy: 0
                    property real sx: 0
                    property real sy: 0
                    property real sW: 0
                    property real sH: 0
                    onPressed: mouse => {
                        var p = mapToItem(null, mouse.x, mouse.y)
                        startPx = p.x
                        startPy = p.y
                        sx = root.winX
                        sy = root.winY
                        sW = root.winW
                        sH = root.winH
                    }
                    onPositionChanged: mouse => {
                        if (!pressed) return
                        var p = mapToItem(null, mouse.x, mouse.y)
                        var dx = p.x - startPx
                        var dy = p.y - startPy
                        var nx = sx, ny = sy, nw = sW, nh = sH
                        if (d[1]) nw = root.clamp(sW + dx, root.minW, root.sw - sx)
                        if (d[0]) { nw = root.clamp(sW - dx, root.minW, sx + sW); nx = sx + sW - nw }
                        if (d[3]) nh = root.clamp(sH + dy, root.minH, root.sh - sy)
                        if (d[2]) { nh = root.clamp(sH - dy, root.minH, sy + sH); ny = sy + sH - nh }
                        root.winX = nx
                        root.winY = ny
                        root.winW = nw
                        root.winH = nh
                    }
                    onReleased: root.persistSize()
                }
            }

            // grip marks in the bottom-right corner
            Repeater {
                model: 3
                Rectangle {
                    required property int index
                    visible: !root.maximized
                    width: 3
                    height: 3
                    radius: 1.5
                    color: "#aaf2fbff"
                    x: card.width - 12 - index * 5
                    y: card.height - 12
                    opacity: 0.8
                }
            }
        }
    }

    function syncView() {
        if (loader.item && loader.item.viewHeight !== undefined) loader.item.viewHeight = flick.height
    }
}

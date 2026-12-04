import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "SwitcherLayouts.js" as Layouts
import qs as Shell

// Full-screen picker for wallpapers and themes (look chosen in Settings -> SWITCHER):
//   slant, fan, strips, ring            - the first four
//   spotlight, grid, stack, wheel, bubbles - five more
// Keys: SUPER+ALT+T opens the theme picker, SUPER+ALT+P the wallpaper picker (see scripts/install-keybinds.sh).
// Keys: left/right (or scroll) move, Enter applies, Esc cancels, type to filter, click a card to select / apply.
Scope {
    id: root

    property bool opened: false
    property string mode: "theme"             // theme | wallpaper
    property string style: "strips"           // slant | fan | strips | ring
    property var items: []
    property string filter: ""
    property int index: 0
    property real pos: 0                      // animated version of index
    property bool snap: false                 // set pos without animation
    property bool loading: false

    Behavior on pos {
        enabled: !root.snap
        NumberAnimation { duration: 380; easing.type: Easing.OutCubic }
    }
    property real appear: opened ? 1.0 : 0.0
    Behavior on appear { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

    readonly property real sw: Quickshell.screens.length > 0 ? Quickshell.screens[0].width : 1920
    readonly property real sh: Quickshell.screens.length > 0 ? Quickshell.screens[0].height : 1080
    readonly property real u: sh / 1080
    readonly property real cx: sw / 2
    readonly property real cy: sh / 2
    readonly property var chrome: Layouts.chrome(style, u)
    readonly property int cols: 4                      // columns of the grid style

    readonly property var shown: {
        var q = filter.toLowerCase()
        if (q === "") return items
        var out = []
        for (var i = 0; i < items.length; i++)
            if (items[i].name.toLowerCase().indexOf(q) >= 0) out.push(items[i])
        return out
    }

    function goTo(i) {
        var n = shown.length
        if (n === 0) return
        index = Math.max(0, Math.min(n - 1, i))
        pos = index
    }

    function step(n) { goTo(index + n) }

    function show(m) {
        mode = m === "wallpaper" ? "wallpaper" : "theme"
        style = mode === "theme" ? Shell.ZSettings.themeStyle : Shell.ZSettings.wallpaperStyle
        filter = ""
        items = []
        loading = true
        dataProc.command = ["python3", Quickshell.shellPath("scripts/switcher-data.py"), mode === "theme" ? "themes" : "wallpapers"]
        dataProc.running = true
        opened = true
    }

    function hide() { opened = false }

    function loaded(text) {
        try {
            var o = JSON.parse(text)
            snap = true
            items = o.items
            index = Math.min(Math.max(0, o.current), Math.max(0, o.items.length - 1))
            pos = index
            snap = false
        } catch (e) {
        }
        loading = false
    }

    function apply() {
        var it = shown[index]
        if (!it) return
        applyProc.command = mode === "theme" ? ["omarchy", "theme", "set", it.id] : ["omarchy", "theme", "bg", "set", it.id]
        applyProc.running = true
        hide()
    }

    onFilterChanged: {
        snap = true
        index = 0
        pos = 0
        snap = false
    }

    Process { id: applyProc }
    Process {
        id: dataProc
        stdout: StdioCollector { onStreamFinished: root.loaded(text) }
    }

    // Hyprland global shortcuts: bind them with  hl.bind("SUPER + ALT + T", hl.dsp.global("liqma:theme"))
    // (scripts/install-keybinds.sh does that for you). Pressing the key again closes the picker.
    GlobalShortcut {
        appid: "liqma"
        name: "theme"
        description: "Open the theme switcher"
        onPressed: { if (root.opened && root.mode === "theme") root.hide(); else root.show("theme") }
    }
    GlobalShortcut {
        appid: "liqma"
        name: "wallpaper"
        description: "Open the wallpaper switcher"
        onPressed: { if (root.opened && root.mode === "wallpaper") root.hide(); else root.show("wallpaper") }
    }

    // qs ipc call switcher show theme|wallpaper
    IpcHandler {
        target: "switcher"
        function show(mode: string): void { root.show(mode) }
        function hide(): void { root.hide() }
    }

    PanelWindow {
        id: win
        visible: root.appear > 0.01
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "zephyr-switcher"
        WlrLayershell.keyboardFocus: root.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Item {
            id: stage
            anchors.fill: parent
            opacity: root.appear
            focus: true

            Keys.onPressed: event => {
                var k = event.key
                if (k === Qt.Key_Escape) {
                    if (root.filter !== "") root.filter = ""
                    else root.hide()
                } else if (k === Qt.Key_Left) root.step(-1)
                else if (k === Qt.Key_Right) root.step(1)
                else if (k === Qt.Key_Up) root.step(root.style === "grid" ? -root.cols : -1)
                else if (k === Qt.Key_Down) root.step(root.style === "grid" ? root.cols : 1)
                else if (k === Qt.Key_PageUp) root.step(-5)
                else if (k === Qt.Key_PageDown) root.step(5)
                else if (k === Qt.Key_Home) root.goTo(0)
                else if (k === Qt.Key_End) root.goTo(root.shown.length - 1)
                else if (k === Qt.Key_Return || k === Qt.Key_Enter) root.apply()
                else if (k === Qt.Key_Backspace) root.filter = root.filter.slice(0, -1)
                else if (event.text.length === 1 && event.text >= " ") root.filter += event.text
                event.accepted = true
            }

            Connections {
                target: root
                function onOpenedChanged() { if (root.opened) stage.forceActiveFocus() }
            }

            // spotlight: the selected picture fills the whole screen
            Image {
                anchors.fill: parent
                visible: root.chrome.bgPicture
                source: root.chrome.bgPicture && root.shown[root.index] ? root.shown[root.index].image : ""
                asynchronous: true
                smooth: true
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 1920
                sourceSize.height: 1080
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 250 } }
            }

            Rectangle {
                anchors.fill: parent
                color: root.chrome.scrim
            }

            // darker band behind the thumbnails so they stay readable on a bright picture
            Rectangle {
                visible: root.chrome.bgPicture
                x: 0
                width: parent.width
                y: parent.height - 300 * root.u
                height: 300 * root.u
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#00000000" }
                    GradientStop { position: 1.0; color: "#dd000000" }
                }
            }

            // click on the empty background closes, the wheel moves
            MouseArea {
                anchors.fill: parent
                onClicked: root.hide()
                onWheel: wheel => root.step(wheel.angleDelta.y > 0 ? -1 : 1)
            }

            // ---------- cards ----------
            Repeater {
                model: root.shown

                Item {
                    id: card
                    required property int index
                    required property var modelData
                    readonly property real d: root.style === "grid" ? Math.sqrt(Math.pow((index % root.cols) - ((Math.round(root.pos)) % root.cols), 2) + Math.pow(Math.floor(index / root.cols) - Math.floor(Math.round(root.pos) / root.cols), 2)) : index - root.pos
                    readonly property var st: root.style === "grid" ? Layouts.gridState(index, root.pos, root.cols, root.u) : Layouts.layout(root.style, d, root.u)

                    visible: (root.style === "grid" ? true : Math.abs(d) < 10) && st.opacity > 0.01
                    width: Math.max(1, st.w)
                    height: Math.max(1, st.h)
                    x: root.cx + st.x - width / 2
                    y: root.cy + st.y - height / 2
                    z: st.z
                    opacity: st.opacity
                    rotation: st.rot
                    scale: st.scale

                    transform: [
                        Rotation {
                            origin.x: card.width / 2
                            origin.y: card.height / 2
                            axis.x: 0
                            axis.y: 1
                            axis.z: 0
                            angle: card.st.rotY
                        },
                        // slant: x' = x - skew * (y - h/2), a parallelogram
                        Matrix4x4 {
                            matrix: Qt.matrix4x4(1, -card.st.skew, 0, card.st.skew * card.height / 2,
                                                 0, 1, 0, 0,
                                                 0, 0, 1, 0,
                                                 0, 0, 0, 1)
                        }
                    ]

                    // placeholder shown while the picture loads
                    Rectangle {
                        anchors.fill: parent
                        radius: Math.min(card.st.round < 0 ? card.width / 2 : card.st.round, Math.min(card.width, card.height) / 2)
                        color: "#22283a"
                        Text {
                            anchors.centerIn: parent
                            visible: img.status !== Image.Ready
                            text: card.modelData.name
                            color: "#7f8bb0"
                            font.pixelSize: 14
                            font.family: "monospace"
                        }
                    }

                    // the picture itself (cropped to the card), then drawn through a shader: rounded corners,
                    // darker when not selected, frame on the selected card
                    Image {
                        id: img
                        anchors.fill: parent
                        source: card.visible ? card.modelData.image : ""
                        asynchronous: true
                        smooth: true
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.width: 720
                        sourceSize.height: 720
                    }
                    ShaderEffectSource {
                        id: tex
                        sourceItem: img
                        hideSource: true
                        live: true
                        visible: false
                    }
                    ShaderEffect {
                        anchors.fill: parent
                        property variant source: tex
                        property real radius: card.st.round
                        property real borderW: 3
                        property real borderA: Math.max(0, 1 - Math.abs(card.d))
                        property real dim: 1 - card.st.bright
                        property vector2d resolution: Qt.vector2d(width, height)
                        property color borderColor: root.chrome.accent
                        fragmentShader: Qt.resolvedUrl("CardImage.frag.qsb")
                    }

                    // some styles show the name on every card
                    Text {
                        visible: root.chrome.cardNames
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 10
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width - 16
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: card.modelData.name
                        color: "#eaf1ff"
                        font.pixelSize: 15
                        font.bold: true
                        font.family: "monospace"
                        style: Text.Outline
                        styleColor: "#cc000000"
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (card.index === root.index) root.apply()
                            else root.goTo(card.index)
                        }
                        onWheel: wheel => root.step(wheel.angleDelta.y > 0 ? -1 : 1)
                    }
                }
            }

            // ---------- header, name, hints ----------
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.cy + root.chrome.headerY
                z: 500
                text: (root.mode === "theme" ? "THEME" : "BACKGROUND") + "       "
                      + (root.shown.length > 0 ? (root.index + 1) + " / " + root.shown.length : "0 / 0")
                      + (root.filter !== "" ? "       filter: " + root.filter : "")
                color: "#7aa2c8"
                font.pixelSize: 13
                font.letterSpacing: 4
                font.family: "monospace"
            }

            Rectangle {
                visible: root.chrome.showName
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.cy + root.chrome.nameY - 14
                z: 500
                width: 190 * root.u
                height: 2
                radius: 1
                color: root.chrome.accent
                opacity: 0.7
            }
            Text {
                visible: root.chrome.showName
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.cy + root.chrome.nameY
                z: 500
                text: root.shown[root.index] ? root.shown[root.index].name : ""
                color: "#b9c8ff"
                font.pixelSize: 24
                font.bold: true
                font.family: "monospace"
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.cy + root.chrome.hintY
                z: 500
                text: "←  →  scroll navigate        Enter  apply        Esc  cancel        type to filter"
                color: "#6f7ba3"
                font.pixelSize: 12
                font.letterSpacing: 1
                font.family: "monospace"
            }
            Text {
                visible: root.loading || (root.shown.length === 0)
                anchors.centerIn: parent
                z: 500
                text: root.loading ? "Loading ..." : "Nothing found"
                color: "#8fa0d8"
                font.pixelSize: 18
                font.family: "monospace"
            }
        }
    }
}

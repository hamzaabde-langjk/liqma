import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

// Draws a water frame around Omarchy's own plugin panels (Wi-Fi, Bongo Cat, ...).
// It watches Hyprland for layer-surfaces opening/closing, asks hyprctl for the geometry of the
// newest partial-screen one, and floats a click-through water border over it.
Scope {
    id: root

    readonly property real pad: 34
    property bool debug: true            // logs the layer list on every open/close

    property rect geom: Qt.rect(0, 0, 0, 0)
    property bool shown: false
    property real appear: shown ? 1.0 : 0.0
    Behavior on appear { NumberAnimation { duration: 480; easing.type: Easing.OutCubic } }

    readonly property real sw: Quickshell.screens.length > 0 ? Quickshell.screens[0].width : 1920
    readonly property real sh: Quickshell.screens.length > 0 ? Quickshell.screens[0].height : 1080
    readonly property real padL: Math.max(0, Math.min(pad, geom.x))
    readonly property real padT: Math.max(0, Math.min(pad, geom.y))
    readonly property real padR: Math.max(0, Math.min(pad, sw - (geom.x + geom.width)))
    readonly property real padB: Math.max(0, Math.min(pad, sh - (geom.y + geom.height)))

    // ---------- find the panel ----------
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "openlayer" || event.name === "closelayer") scanTimer.restart()
        }
    }

    Timer {
        id: scanTimer
        interval: 90
        onTriggered: if (!scan.running) scan.running = true
    }

    Process {
        id: scan
        command: ["hyprctl", "layers", "-j"]
        stdout: StdioCollector {
            onStreamFinished: root.handle(text)
        }
    }

    // layers that must never get a frame
    function ignored(ns) {
        return /^omarchy-bar$/i.test(ns) || /dismiss|background|wallpaper|osd|notif|mako|^zephyr|lock/i.test(ns)
    }

    function handle(text) {
        var data
        try { data = JSON.parse(text) } catch (e) { return }

        var names = []
        var best = null
        for (var mon in data) {
            var levels = data[mon].levels
            for (var lv in levels) {
                if (lv !== "2" && lv !== "3") continue          // top and overlay only
                var arr = levels[lv]
                for (var i = 0; i < arr.length; i++) {
                    var L = arr[i]
                    var ns = L.namespace || ""
                    names.push(ns + "[" + L.w + "x" + L.h + "]")
                    if (ignored(ns)) continue
                    if (L.w < 100 || L.h < 60) continue                       // hot-edge strips, tiny things
                    if (L.w > sw * 0.9 || L.h > sh * 0.95) continue           // bars and full-screen overlays
                    best = L                                                  // newest wins
                }
            }
        }

        if (debug) console.log("[PluginFrame] layers:", names.join(", "), "->", best ? best.namespace : "none")

        if (best) {
            geom = Qt.rect(best.x, best.y, best.w, best.h)
            shown = true
        } else {
            shown = false
        }
    }

    Component.onCompleted: scanTimer.restart()

    // ---------- the water frame ----------
    PanelWindow {
        id: frameWin
        visible: root.appear > 0.01 && root.geom.width > 0
        anchors {
            left: true
            top: true
        }
        margins {
            left: root.geom.x - root.padL
            top: root.geom.y - root.padT
        }
        implicitWidth: root.padL + root.geom.width + root.padR
        implicitHeight: root.padT + root.geom.height + root.padB
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "zephyr-frame"

        // click-through: empty input region, so the Omarchy panel below keeps every click
        mask: Region {}

        AudioTexture { id: atex }

        property real t: 0
        FrameAnimation {
            running: root.appear > 0.01
            onTriggered: frameWin.t += Math.min(frameTime, 0.05)
        }

        ShaderEffect {
            anchors.fill: parent
            property real time: frameWin.t
            property real appear: root.appear
            property vector4d rect: Qt.vector4d(root.padL, root.padT, root.geom.width, root.geom.height)
            property vector2d resolution: Qt.vector2d(width, height)
            property variant audio: atex.texture
            fragmentShader: Qt.resolvedUrl("WaterFrame.frag.qsb")
        }
    }
}

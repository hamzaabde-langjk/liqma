import QtQuick
import Quickshell
import Quickshell.Wayland
import qs as Shell
import qs.components as Components
import qs.components.bar as BarItems

// The main bar with full control from Settings -> BAR:
// top or bottom, size, theme (liquid / glass / solid / neon), accent colour, cava effect on or off,
// and which widgets are shown. It replaces SlimeBar (keep SlimeBar.qml, you can switch back in Main.qml).
PanelWindow {
    id: bar

    readonly property bool atBottom: Shell.ZSettings.barPosition === "bottom"
    readonly property real barH: Shell.ZSettings.barHeight
    readonly property real baseH: Shell.Config.barHeight          // size the widgets were designed for
    readonly property real sc: barH / baseH
    readonly property string theme: Shell.ZSettings.barTheme
    readonly property bool liquid: theme === "liquid"
    property real extraHeight: 260                                // room for the water you pull out of the bar

    visible: Shell.ZSettings.barEnabled
    implicitHeight: barH + extraHeight
    exclusiveZone: barH
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "zephyr-bar"

    anchors {
        top: !atBottom
        bottom: atBottom
        left: true
        right: true
    }

    // only the strip of the bar takes input
    mask: Region { item: hitArea }

    // ---------- state ----------
    property real time: 0
    property vector2d velocity: Qt.vector2d(0, 0)
    property real lastPx: -1000
    property real lastPy: -1000

    // pointer in bar space: x along the bar, y = distance from the screen edge
    property real rawX: ma.pressed ? ma.mouseX : hh.point.position.x
    property real rawY: ma.pressed ? ma.mouseY : hh.point.position.y
    readonly property bool hasPointer: ma.pressed || hh.hovered
    readonly property vector2d pointer: hasPointer ? Qt.vector2d(rawX, atBottom ? height - rawY : rawY) : Qt.vector2d(-1000, -1000)
    // the same, for the widgets (they live in an 80 px design space)
    readonly property vector2d widgetPointer: hasPointer ? Qt.vector2d(rawX, (atBottom ? height - rawY : rawY) / sc) : Qt.vector2d(-1000, -1000)

    // grabbed water
    property bool grabbed: false
    property real lumpR: 28
    property real anchorX: 0
    property real bx: 0
    property real by: 0
    property real vx: 0
    property real vy: 0
    property real neckK: 0
    readonly property real restY: barH * 0.45
    property vector4d blob: Qt.vector4d(-1000, -1000, 0, 0)
    property vector4d neckA: Qt.vector4d(-1000, -1000, 0, 0)
    property vector4d neckB: Qt.vector4d(-1000, -1000, 0, 0)
    property vector4d splash: Qt.vector4d(0, -100, 0, 0)

    // colour that drifts while music plays
    property real hueShift: 0
    property real hueAmount: 0
    property real lastSound: 0
    property bool musicActive: false
    readonly property real finalHue: Shell.ZSettings.barHue * 6.2831853
                                     + (Shell.ZSettings.barMusicColor && Shell.ZSettings.barCava ? hueShift * hueAmount : 0)

    function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }

    Behavior on hueShift { NumberAnimation { duration: 1400; easing.type: Easing.InOutQuad } }
    Behavior on hueAmount { NumberAnimation { duration: 1200; easing.type: Easing.InOutQuad } }

    onMusicActiveChanged: {
        hueAmount = musicActive ? 1 : 0
        if (musicActive) hueShift += 1.5 + Math.random() * 3.0
    }

    Timer {
        interval: 120
        running: bar.visible && Shell.ZSettings.barCava
        repeat: true
        onTriggered: {
            var v = Shell.Cava.values
            var s = 0
            for (var i = 0; i < v.length; i++) s += v[i]
            if (v.length > 0 && s / v.length > 0.02) bar.lastSound = Date.now()
            bar.musicActive = (Date.now() - bar.lastSound) < 1500
        }
    }

    Timer {
        interval: 2200
        running: bar.musicActive
        repeat: true
        onTriggered: bar.hueShift += 1.5 + Math.random() * 3.0
    }

    // ---------- animation + water physics ----------
    FrameAnimation {
        running: bar.visible
        onTriggered: {
            var dt = Math.min(frameTime, 0.05)
            bar.time += dt

            var p = bar.pointer
            if (p.x > -500 && bar.lastPx > -500)
                bar.velocity = Qt.vector2d((p.x - bar.lastPx) * 0.5, (p.y - bar.lastPy) * 0.5)
            else
                bar.velocity = Qt.vector2d(bar.velocity.x * 0.9, bar.velocity.y * 0.9)
            bar.lastPx = p.x
            bar.lastPy = p.y

            if (!bar.liquid) return

            var tx, ty, k, c
            if (bar.grabbed) {
                tx = bar.clamp(p.x, 0, bar.width)
                ty = bar.clamp(p.y, 0, bar.height - bar.lumpR)
                k = 220; c = 17
            } else {
                tx = bar.anchorX
                ty = bar.restY
                k = 140; c = 10
            }
            bar.vx += ((tx - bar.bx) * k - bar.vx * c) * dt
            bar.vy += ((ty - bar.by) * k - bar.vy * c) * dt
            bar.bx += bar.vx * dt
            bar.by += bar.vy * dt

            var ax = bar.anchorX, ay = bar.restY
            var dist = Math.hypot(bar.bx - ax, bar.by - ay)
            var t = bar.clamp(dist / 40, 0, 1)
            t = t * t * (3 - 2 * t)

            bar.neckK += ((bar.grabbed ? 1 : 0) - bar.neckK) * 0.3
            var taper = bar.clamp(1 - dist / 380, 0, 1)
            var nr = bar.lumpR * 0.7 * taper * bar.neckK * t

            bar.blob = Qt.vector4d(bar.bx, bar.by, bar.lumpR * t, 0)
            bar.neckA = Qt.vector4d(ax + (bar.bx - ax) * 0.33, ay + (bar.by - ay) * 0.33, nr, 0)
            bar.neckB = Qt.vector4d(ax + (bar.bx - ax) * 0.66, ay + (bar.by - ay) * 0.66, nr * 0.85, 0)
        }
    }

    // ---------- visuals ----------
    Components.AudioTexture { id: atex }

    Item {
        id: surface
        anchors.fill: parent

        HoverHandler { id: hh }

        // liquid theme
        Components.SlimeShader {
            anchors.fill: parent
            visible: bar.liquid
            time: bar.time
            barH: bar.barH
            resolution: Qt.vector2d(width, height)
            mousePos: bar.pointer
            mouseVelocity: bar.velocity
            isDragging: bar.grabbed ? 1.0 : 0.0
            blob: bar.blob
            neckA: bar.neckA
            neckB: bar.neckB
            splash: bar.splash
            audio: atex.texture
            hueShift: bar.finalHue
            hueAmount: 1.0
            flipV: bar.atBottom ? 1.0 : 0.0
            audioOn: Shell.ZSettings.barCava ? 1.0 : 0.0
        }

        // glass / solid / neon themes
        ShaderEffect {
            anchors.fill: parent
            visible: !bar.liquid
            property real time: bar.time
            property real barH: bar.barH
            property real style: bar.theme === "glass" ? 1.0 : (bar.theme === "solid" ? 2.0 : 3.0)
            property real hue: bar.finalHue
            property real audioOn: Shell.ZSettings.barCava ? 1.0 : 0.0
            property real flipV: bar.atBottom ? 1.0 : 0.0
            property vector2d resolution: Qt.vector2d(width, height)
            property vector2d mousePos: bar.pointer
            property variant audio: atex.texture
            fragmentShader: Qt.resolvedUrl("BarFlat.frag.qsb")
        }

        // strip that takes the input
        Item {
            id: hitArea
            x: 0
            y: bar.atBottom ? bar.height - bar.barH : 0
            width: bar.width
            height: bar.barH
        }

        // press on the bare bar = grab the water (widgets on top keep their own clicks)
        MouseArea {
            id: ma
            anchors.fill: parent
            enabled: bar.liquid && Shell.ZSettings.barGrab
            onPressed: mouse => {
                bar.anchorX = mouse.x
                bar.bx = mouse.x
                bar.by = bar.restY
                bar.vx = 0
                bar.vy = 0
                bar.grabbed = true
            }
            onReleased: {
                bar.grabbed = false
                var dist = Math.hypot(bar.bx - bar.anchorX, bar.by - bar.restY)
                bar.splash = Qt.vector4d(bar.anchorX, bar.time, Math.min(dist / 10, 14), 0)
            }
        }

        // ---------- widgets (designed for an 80 px bar, scaled to the chosen size) ----------
        Item {
            id: content
            x: 0
            y: bar.atBottom ? bar.height - bar.barH : 0
            width: bar.width / bar.sc
            height: bar.baseH
            scale: bar.sc
            transformOrigin: Item.TopLeft
            z: 100

            Row {
                id: leftGroup
                anchors.left: parent.left
                anchors.leftMargin: 20
                anchors.verticalCenter: parent.verticalCenter
                spacing: 20

                BarItems.Workspace {
                    visible: Shell.ZSettings.showWorkspace
                    mousePos: bar.widgetPointer
                    waterTime: bar.time
                }

                Components.FastMusicLine {
                    visible: Shell.ZSettings.showMusic
                    mousePos: bar.widgetPointer
                    waterTime: bar.time
                }
            }

            Row {
                id: rightGroup
                anchors.right: parent.right
                anchors.rightMargin: 20
                anchors.verticalCenter: parent.verticalCenter

                BarItems.Clock {
                    visible: Shell.ZSettings.showClock
                    mousePos: bar.widgetPointer
                    waterTime: bar.time
                }
            }

            Components.Separator {
                visible: Shell.ZSettings.showMusic
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: leftGroup.right
                anchors.leftMargin: 20
                anchors.right: rightGroup.left
                anchors.rightMargin: 20
                height: bar.baseH
                mousePos: bar.widgetPointer
                waterTime: bar.time
            }
        }
    }
}

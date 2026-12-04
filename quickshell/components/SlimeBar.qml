import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

import qs
import qs.components as Components
import qs.components.bar as BarItems

PanelWindow {
    id: slimeBar

    readonly property real barH: Config.barHeight
    property real extraHeight: 260

    implicitHeight: barH + extraHeight
    exclusiveZone: barH
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay

    anchors {
        top: true
        left: true
        right: true
    }

    mask: Region { item: hitArea }

    property real time: 0.0
    property vector2d mousePos: Qt.vector2d(-1000, -1000)
    property vector2d mouseVelocity: Qt.vector2d(0, 0)
    property vector2d lastMousePos: Qt.vector2d(0, 0)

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

    function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }

    Timer {
        interval: 16
        running: true
        repeat: true
        onTriggered: {
            var dt = 0.016
            slimeBar.time += dt
            slimeBar.mouseVelocity = Qt.vector2d(slimeBar.mouseVelocity.x * 0.9,
                                                 slimeBar.mouseVelocity.y * 0.9)

            var tx, ty, k, c
            if (slimeBar.grabbed) {
                tx = slimeBar.clamp(ma.mouseX, 0, slimeBar.width)
                ty = slimeBar.clamp(ma.mouseY, 0, slimeBar.height - slimeBar.lumpR)
                k = 220; c = 17
            } else {
                tx = slimeBar.anchorX
                ty = slimeBar.restY
                k = 140; c = 10
            }

            slimeBar.vx += ((tx - slimeBar.bx) * k - slimeBar.vx * c) * dt
            slimeBar.vy += ((ty - slimeBar.by) * k - slimeBar.vy * c) * dt
            slimeBar.bx += slimeBar.vx * dt
            slimeBar.by += slimeBar.vy * dt

            var ax = slimeBar.anchorX, ay = slimeBar.restY
            var dist = Math.hypot(slimeBar.bx - ax, slimeBar.by - ay)
            var t = slimeBar.clamp(dist / 40, 0, 1)
            t = t * t * (3 - 2 * t)

            slimeBar.neckK += ((slimeBar.grabbed ? 1 : 0) - slimeBar.neckK) * 0.3
            var taper = slimeBar.clamp(1 - dist / 380, 0, 1)
            var nr = slimeBar.lumpR * 0.7 * taper * slimeBar.neckK * t

            slimeBar.blob = Qt.vector4d(slimeBar.bx, slimeBar.by, slimeBar.lumpR * t, 0)
            slimeBar.neckA = Qt.vector4d(ax + (slimeBar.bx - ax) * 0.33,
                                         ay + (slimeBar.by - ay) * 0.33, nr, 0)
            slimeBar.neckB = Qt.vector4d(ax + (slimeBar.bx - ax) * 0.66,
                                         ay + (slimeBar.by - ay) * 0.66, nr * 0.85, 0)
        }
    }

    Process {
        id: cursorTracker
        command: ["hyprctl", "cursorpos"]
        stdout: SplitParser {
            onRead: data => {
                var pos = data.trim().split(/[\s,]+/)
                if (pos.length < 2) return
                var x = parseInt(pos[0]), y = parseInt(pos[1])
                if (isNaN(x) || isNaN(y)) return
                if (y >= 0 && y <= slimeBar.barH) {
                    slimeBar.mouseVelocity = Qt.vector2d((x - slimeBar.lastMousePos.x) * 0.5,
                                                         (y - slimeBar.lastMousePos.y) * 0.5)
                    slimeBar.mousePos = Qt.vector2d(x, y)
                    slimeBar.lastMousePos = Qt.vector2d(x, y)
                } else {
                    slimeBar.mousePos = Qt.vector2d(-1000, -1000)
                }
            }
        }
    }

    Timer {
        interval: 33
        running: true
        repeat: true
        onTriggered: if (!cursorTracker.running) cursorTracker.running = true
    }

    // ---------- audio (cava) ----------
    readonly property int audioBars: 64
    property var audioValues: []

    Process {
        id: cava
        running: true
        command: ["cava", "-p", Quickshell.shellPath("cava.conf")]
        stdout: SplitParser {
            onRead: data => {
                var parts = data.split(";")
                var out = []
                for (var i = 0; i < slimeBar.audioBars; i++) {
                    var v = parseFloat(parts[i])
                    out.push(isNaN(v) ? 0 : Math.min(1, v / 100))
                }
                slimeBar.audioValues = out; slimeBar.noteSound(out)
            }
        }
    }

    // 64x1 px strip, one pixel per bar -> used as a texture by the shader
    Item {
        id: audioRow
        width: slimeBar.audioBars
        height: 1
        Repeater {
            model: slimeBar.audioBars
            Rectangle {
                x: index
                width: 1
                height: 1
                property real v: slimeBar.audioValues.length > index ? slimeBar.audioValues[index] : 0
                color: Qt.rgba(v, v, v, 1)
            }
        }
    }
    ShaderEffectSource {
        id: audioSource
        sourceItem: audioRow
        textureSize: Qt.size(slimeBar.audioBars, 1)
        smooth: true
        live: true
        visible: false
        hideSource: true
    }

    // ---------- music colour ----------
    property real hueShift: 0
    property real hueAmount: 0
    property real lastSound: 0
    property bool musicActive: false

    function noteSound(vals) {
        var sum = 0
        for (var i = 0; i < vals.length; i++) sum += vals[i]
        if (vals.length > 0 && sum / vals.length > 0.02)
            lastSound = Date.now()
    }

    Behavior on hueShift { NumberAnimation { duration: 1400; easing.type: Easing.InOutQuad } }
    Behavior on hueAmount { NumberAnimation { duration: 1200; easing.type: Easing.InOutQuad } }

    // music counts as "playing" until 1.5 s of silence
    Timer {
        interval: 250
        running: true
        repeat: true
        onTriggered: slimeBar.musicActive = (Date.now() - slimeBar.lastSound) < 1500
    }

    onMusicActiveChanged: {
        hueAmount = musicActive ? 1 : 0
        if (musicActive) hueShift += 1.5 + Math.random() * 3.0
    }

    // new random colour every 2.2 s while music plays
    Timer {
        interval: 2200
        running: slimeBar.musicActive
        repeat: true
        onTriggered: slimeBar.hueShift += 1.5 + Math.random() * 3.0
    }

    Components.SlimeShader {
        anchors.fill: parent
        time: slimeBar.time
        barH: slimeBar.barH
        resolution: Qt.vector2d(slimeBar.width, slimeBar.height)
        mousePos: slimeBar.mousePos
        mouseVelocity: slimeBar.mouseVelocity
        isDragging: slimeBar.grabbed ? 1.0 : 0.0
        blob: slimeBar.blob
        neckA: slimeBar.neckA
        neckB: slimeBar.neckB
        splash: slimeBar.splash
        audio: audioSource
        hueShift: slimeBar.hueShift
        hueAmount: slimeBar.hueAmount
    }

    Item {
        id: hitArea
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: slimeBar.barH
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true

        onPressed: mouse => {
            slimeBar.anchorX = mouse.x
            slimeBar.bx = mouse.x
            slimeBar.by = slimeBar.restY
            slimeBar.vx = 0
            slimeBar.vy = 0
            slimeBar.grabbed = true
        }
        onReleased: {
            slimeBar.grabbed = false
            var dist = Math.hypot(slimeBar.bx - slimeBar.anchorX, slimeBar.by - slimeBar.restY)
            slimeBar.splash = Qt.vector4d(slimeBar.anchorX, slimeBar.time,
                                          Math.min(dist / 10, 14), 0)
        }
    }

    // ===== Widgets =====
    Item {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: slimeBar.barH
        z: 9999
        clip: true          // ✅ يمنع الفيض على اليمين

        // ⬅️ اليسار: Workspace + Music
        Row {
            id: leftGroup
            anchors.left: parent.left
            anchors.leftMargin: 20
            anchors.verticalCenter: parent.verticalCenter
            spacing: 20

            BarItems.Workspace {
                mousePos: slimeBar.mousePos
                waterTime: slimeBar.time
            }

            Components.FastMusicLine {
                mousePos: slimeBar.mousePos
                waterTime: slimeBar.time
            }
        }

        // ➡️ اليمين: Clock
        Row {
            id: rightGroup
            anchors.right: parent.right
            anchors.rightMargin: 20
            anchors.verticalCenter: parent.verticalCenter

            BarItems.Clock {
                mousePos: slimeBar.mousePos
                waterTime: slimeBar.time
            }
        }

        // ⬅️➡️ الوسط: Separator — من نهاية Music إلى بداية Clock
        Components.Separator {
            id: separator
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: leftGroup.right
            anchors.leftMargin: 20
            anchors.right: rightGroup.left
            anchors.rightMargin: 20
            height: slimeBar.barH
            mousePos: slimeBar.mousePos
            waterTime: slimeBar.time
        }
    }
}

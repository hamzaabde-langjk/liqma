import QtQuick

// A vertical glass tube filled with water. value (0..1) is the water level.
Item {
    id: root

    property real value: 0.5
    property real hue: 0.0
    property bool dimmed: false
    property bool active: true
    property bool interactive: true
    property real wheelStep: 0.03
    readonly property bool pressed: ma.pressed

    signal moved(real v)

    implicitWidth: 80
    implicitHeight: 330

    // smoothed level shown on screen
    property real shown: value
    Behavior on shown { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    property real dimV: dimmed ? 1.0 : 0.0
    Behavior on dimV { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

    property real time: 0
    property real agitation: 0
    property real slosh: 0
    property real sloshV: 0
    property real lastShown: value

    FrameAnimation {
        running: root.active
        onTriggered: {
            var dt = Math.min(frameTime, 0.05)
            root.time += dt

            var sdv = root.shown - root.lastShown
            root.lastShown = root.shown

            // more motion while the level changes or the tube is held
            var a = root.agitation * Math.exp(-dt * 2.2) + Math.abs(sdv) * 14
            if (root.pressed) a += 0.02
            root.agitation = Math.min(1, a)

            // damped spring: level jumps tilt the surface and it sloshes back
            root.sloshV += sdv * 60
            root.sloshV += (-60 * root.slosh - 5 * root.sloshV) * dt
            root.slosh = Math.max(-0.5, Math.min(0.5, root.slosh + root.sloshV * dt))
        }
    }

    ShaderEffect {
        anchors.fill: parent
        property real time: root.time
        property real level: root.shown
        property real agitation: root.agitation
        property real slosh: root.slosh
        property real dim: root.dimV
        property real hueShift: root.hue
        property vector2d resolution: Qt.vector2d(width, height)
        fragmentShader: Qt.resolvedUrl("WaterSlider.frag.qsb")
    }

    function valueAt(y) {
        var y0 = 5
        var y1 = height - 5
        return Math.max(0, Math.min(1, (y1 - y) / (y1 - y0)))
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: root.interactive
        onPressed: mouse => root.moved(root.valueAt(mouse.y))
        onPositionChanged: mouse => { if (pressed) root.moved(root.valueAt(mouse.y)) }
        onWheel: wheel => {
            var dir = wheel.angleDelta.y > 0 ? 1 : -1
            root.moved(Math.max(0, Math.min(1, root.value + dir * root.wheelStep)))
        }
    }
}

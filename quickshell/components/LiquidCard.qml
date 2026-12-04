import QtQuick

// Liquid card background: deep water, caustics, moving surface line, ripple under the pointer.
Item {
    id: root
    property real radius: 18
    property real t: 0

    FrameAnimation {
        running: root.visible && root.width > 0
        onTriggered: root.t += Math.min(frameTime, 0.05)
    }

    HoverHandler { id: hh }

    ShaderEffect {
        anchors.fill: parent
        property real time: root.t
        property real hover: hh.hovered ? 1.0 : 0.0
        property real radius: root.radius
        property vector2d resolution: Qt.vector2d(width, height)
        property vector2d mouse: hh.hovered ? Qt.vector2d(hh.point.position.x, hh.point.position.y) : Qt.vector2d(-1000, -1000)
        fragmentShader: Qt.resolvedUrl("WaterCard.frag.qsb")
    }
}

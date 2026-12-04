import QtQuick
import qs.Commons

// Liquid background for Omarchy panel cards. Sits behind the panel content.
Item {
    id: root
    anchors.fill: parent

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
        property real radius: Style.cornerRadius || 0
        property vector2d resolution: Qt.vector2d(width, height)
        property vector2d mouse: hh.hovered ? Qt.vector2d(hh.point.position.x, hh.point.position.y) : Qt.vector2d(-1000, -1000)
        fragmentShader: Qt.resolvedUrl("WaterCard.frag.qsb")
    }
}

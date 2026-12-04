import QtQuick

// Horizontal water slider: the water fills the pill from the left. value 0..1
Item {
    id: root
    property string label: ""
    property string valueText: ""
    property real value: 0.5
    property bool active: true
    property bool interactive: true
    signal moved(real v)

    implicitHeight: 46

    property real shown: value
    Behavior on shown { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

    property real time: 0
    FrameAnimation {
        running: root.active
        onTriggered: root.time += Math.min(frameTime, 0.05)
    }

    ShaderEffect {
        anchors.fill: parent
        property real time: root.time
        property real fill: root.shown
        property real press: ma.pressed ? 1.0 : 0.0
        property real dim: 0.0
        property vector2d resolution: Qt.vector2d(width, height)
        fragmentShader: Qt.resolvedUrl("WaterTile.frag.qsb")
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        x: 18
        text: root.label
        color: "#f2fbff"
        font.pixelSize: 12
        font.bold: true
        font.letterSpacing: 1
        font.family: "monospace"
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: 18
        text: root.valueText
        color: "#f2fbff"
        font.pixelSize: 12
        font.family: "monospace"
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: root.interactive
        onPressed: mouse => root.moved(Math.max(0, Math.min(1, mouse.x / width)))
        onPositionChanged: mouse => { if (pressed) root.moved(Math.max(0, Math.min(1, mouse.x / width))) }
    }
}

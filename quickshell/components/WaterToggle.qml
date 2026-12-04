import QtQuick

// A pill (or circle, when width == height) filled with water. level 0..1 = how full.
// compact: shows only a short centred glyph instead of label + sub text.
Item {
    id: root

    property string label: ""
    property string sub: ""
    property string glyph: ""
    property bool compact: false
    property real level: 0.0
    property bool active: true
    property bool unavailable: false
    property bool dimmed: false
    property bool wheelEnabled: false

    signal clicked()
    signal secondaryClicked()
    signal wheeled(int dir)

    implicitWidth: 128
    implicitHeight: 52

    property real shown: level
    Behavior on shown { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }

    property real pressV: ma.pressed ? 1.0 : 0.0
    Behavior on pressV { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

    property real dimV: (unavailable || dimmed) ? 1.0 : 0.0
    Behavior on dimV { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

    property real time: 0
    FrameAnimation {
        running: root.active
        onTriggered: root.time += Math.min(frameTime, 0.05)
    }

    scale: ma.pressed ? 0.96 : 1.0
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    ShaderEffect {
        anchors.fill: parent
        property real time: root.time
        property real fill: root.shown
        property real press: root.pressV
        property real dim: root.dimV
        property vector2d resolution: Qt.vector2d(width, height)
        fragmentShader: Qt.resolvedUrl("WaterTile.frag.qsb")
    }

    Text {
        visible: root.compact
        anchors.centerIn: parent
        text: root.glyph
        color: "#f2fbff"
        font.pixelSize: 10
        font.bold: true
        font.letterSpacing: 1
    }

    Column {
        visible: !root.compact
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: 18
        spacing: 1
        Text {
            text: root.label
            color: "#f2fbff"
            font.pixelSize: 12
            font.bold: true
            font.letterSpacing: 1
        }
        Text {
            text: root.sub
            color: "#cdeeff"
            font.pixelSize: 9
            font.letterSpacing: 1
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: !root.unavailable
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton) root.clicked()
            else root.secondaryClicked()
        }
        onWheel: wheel => {
            if (root.wheelEnabled) root.wheeled(wheel.angleDelta.y > 0 ? 1 : -1)
            else wheel.accepted = false
        }
    }
}

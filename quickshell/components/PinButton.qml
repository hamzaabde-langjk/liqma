import QtQuick

// small round pin switch: filled = pinned in the left dock
Item {
    id: root
    property bool pinned: false
    signal clicked()

    width: 20
    height: 20

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: root.pinned ? "#99f2fbff" : "#22d8f2ff"
        border.width: 1
        border.color: "#aaf2fbff"
        Behavior on color { ColorAnimation { duration: 200 } }

        Rectangle {
            anchors.centerIn: parent
            width: 8
            height: 8
            radius: 4
            color: root.pinned ? "#1f6fc0" : "transparent"
        }
    }

    scale: ma.pressed ? 0.9 : 1.0
    Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }

    MouseArea {
        id: ma
        anchors.fill: parent
        anchors.margins: -4
        onClicked: root.clicked()
    }
}

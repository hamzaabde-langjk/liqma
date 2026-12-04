import QtQuick

// A water-filled circle with a value in it and a small label under it
Item {
    id: root
    property string label: ""
    property string valueText: ""
    property real level: 0
    property bool dimmed: false
    property bool active: true
    property bool wheelEnabled: false

    signal clicked()
    signal wheeled(int dir)

    width: 44
    height: 62

    WaterToggle {
        width: 44
        height: 44
        compact: true
        glyph: root.valueText
        level: root.level
        dimmed: root.dimmed
        active: root.active
        wheelEnabled: root.wheelEnabled
        onClicked: root.clicked()
        onWheeled: dir => root.wheeled(dir)
    }
    Text {
        y: 47
        width: 44
        horizontalAlignment: Text.AlignHCenter
        text: root.label
        color: "#cdeeff"
        font.pixelSize: 9
        font.letterSpacing: 1
        font.family: "monospace"
    }
}

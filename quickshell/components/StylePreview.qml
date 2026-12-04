import QtQuick
import "SwitcherLayouts.js" as Layouts

// A tiny drawing of a switcher style (the same layout code as the real switcher, just smaller)
Item {
    id: root
    property string style: "slant"
    property bool selected: false

    width: 160
    height: 70
    clip: true

    readonly property real u: 0.075

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: "#33071a36"
        border.width: 1
        border.color: root.selected ? "#aaf2fbff" : "#44d8f2ff"
    }

    // spotlight: the whole screen shows the selected picture
    Rectangle {
        visible: root.style === "spotlight"
        anchors.fill: parent
        anchors.margins: 1
        radius: 9
        color: "#2a4f86c6"
    }

    Repeater {
        model: 9
        Rectangle {
            required property int index
            readonly property var st: root.style === "grid" ? Layouts.gridState(index, 4, 3, root.u) : Layouts.layout(root.style, index - 4, root.u)
            width: Math.max(1, st.w)
            height: Math.max(1, st.h)
            x: root.width / 2 + st.x - width / 2
            y: root.height / 2 + st.y - height / 2
            z: st.z
            rotation: st.rot
            scale: st.scale
            opacity: Math.min(1, st.opacity) * (0.4 + 0.6 * st.bright)
            color: index === 4 ? "#8fd0ff" : "#4f86c6"
            radius: st.round < 0 ? width / 2 : Math.min(st.round, Math.min(width, height) / 2)
        }
    }
}

import QtQuick
import Quickshell
import Quickshell.Wayland

// Full-screen, see-through window where the fish you pulled out of the sidebar swim.
// Only the fish themselves take mouse input, everything else clicks through.
Scope {
    id: root
    property var sim

    PanelWindow {
        id: win
        visible: root.sim ? root.sim.anyOut : false
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "zephyr-fish"

        mask: Region { regions: [ Region { item: hit0 }, Region { item: hit1 }, Region { item: hit2 }, Region { item: hit3 }, Region { item: hit4 }, Region { item: hit5 }, Region { item: hit6 }, Region { item: hit7 } ] }

        FishLayer {
            anchors.fill: parent
            sim: root.sim
            origin: Qt.vector2d(0, 0)
        }

        Item {
            id: hit0
            readonly property vector4d s: root.sim ? root.sim.sa0 : Qt.vector4d(-900, -900, 0, -1)
            readonly property bool mine: s.w === 1 || s.w === 2
            width: mine ? s.z * 0.85 : 0
            height: mine ? s.z * 0.5 : 0
            x: s.x - width / 2
            y: s.y - height / 2
            MouseArea {
                anchors.fill: parent
                enabled: hit0.mine
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onPressed: mouse => { var p = mapToItem(null, mouse.x, mouse.y); root.sim.beginDrag(0, p.x, p.y) }
                onPositionChanged: mouse => { if (pressed) { var p = mapToItem(null, mouse.x, mouse.y); root.sim.dragTo(0, p.x, p.y) } }
                onReleased: mouse => { var p = mapToItem(null, mouse.x, mouse.y); root.sim.endDrag(0, p.x, p.y) }
            }
        }

        Item {
            id: hit1
            readonly property vector4d s: root.sim ? root.sim.sa1 : Qt.vector4d(-900, -900, 0, -1)
            readonly property bool mine: s.w === 1 || s.w === 2
            width: mine ? s.z * 0.85 : 0
            height: mine ? s.z * 0.5 : 0
            x: s.x - width / 2
            y: s.y - height / 2
            MouseArea {
                anchors.fill: parent
                enabled: hit1.mine
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onPressed: mouse => { var p = mapToItem(null, mouse.x, mouse.y); root.sim.beginDrag(1, p.x, p.y) }
                onPositionChanged: mouse => { if (pressed) { var p = mapToItem(null, mouse.x, mouse.y); root.sim.dragTo(1, p.x, p.y) } }
                onReleased: mouse => { var p = mapToItem(null, mouse.x, mouse.y); root.sim.endDrag(1, p.x, p.y) }
            }
        }

        Item {
            id: hit2
            readonly property vector4d s: root.sim ? root.sim.sa2 : Qt.vector4d(-900, -900, 0, -1)
            readonly property bool mine: s.w === 1 || s.w === 2
            width: mine ? s.z * 0.85 : 0
            height: mine ? s.z * 0.5 : 0
            x: s.x - width / 2
            y: s.y - height / 2
            MouseArea {
                anchors.fill: parent
                enabled: hit2.mine
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onPressed: mouse => { var p = mapToItem(null, mouse.x, mouse.y); root.sim.beginDrag(2, p.x, p.y) }
                onPositionChanged: mouse => { if (pressed) { var p = mapToItem(null, mouse.x, mouse.y); root.sim.dragTo(2, p.x, p.y) } }
                onReleased: mouse => { var p = mapToItem(null, mouse.x, mouse.y); root.sim.endDrag(2, p.x, p.y) }
            }
        }

        Item {
            id: hit3
            readonly property vector4d s: root.sim ? root.sim.sa3 : Qt.vector4d(-900, -900, 0, -1)
            readonly property bool mine: s.w === 1 || s.w === 2
            width: mine ? s.z * 0.85 : 0
            height: mine ? s.z * 0.5 : 0
            x: s.x - width / 2
            y: s.y - height / 2
            MouseArea {
                anchors.fill: parent
                enabled: hit3.mine
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onPressed: mouse => { var p = mapToItem(null, mouse.x, mouse.y); root.sim.beginDrag(3, p.x, p.y) }
                onPositionChanged: mouse => { if (pressed) { var p = mapToItem(null, mouse.x, mouse.y); root.sim.dragTo(3, p.x, p.y) } }
                onReleased: mouse => { var p = mapToItem(null, mouse.x, mouse.y); root.sim.endDrag(3, p.x, p.y) }
            }
        }

        Item {
            id: hit4
            readonly property vector4d s: root.sim ? root.sim.sa4 : Qt.vector4d(-900, -900, 0, -1)
            readonly property bool mine: s.w === 1 || s.w === 2
            width: mine ? s.z * 0.85 : 0
            height: mine ? s.z * 0.5 : 0
            x: s.x - width / 2
            y: s.y - height / 2
            MouseArea {
                anchors.fill: parent
                enabled: hit4.mine
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onPressed: mouse => { var p = mapToItem(null, mouse.x, mouse.y); root.sim.beginDrag(4, p.x, p.y) }
                onPositionChanged: mouse => { if (pressed) { var p = mapToItem(null, mouse.x, mouse.y); root.sim.dragTo(4, p.x, p.y) } }
                onReleased: mouse => { var p = mapToItem(null, mouse.x, mouse.y); root.sim.endDrag(4, p.x, p.y) }
            }
        }

        Item {
            id: hit5
            readonly property vector4d s: root.sim ? root.sim.sa5 : Qt.vector4d(-900, -900, 0, -1)
            readonly property bool mine: s.w === 1 || s.w === 2
            width: mine ? s.z * 0.85 : 0
            height: mine ? s.z * 0.5 : 0
            x: s.x - width / 2
            y: s.y - height / 2
            MouseArea {
                anchors.fill: parent
                enabled: hit5.mine
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onPressed: mouse => { var p = mapToItem(null, mouse.x, mouse.y); root.sim.beginDrag(5, p.x, p.y) }
                onPositionChanged: mouse => { if (pressed) { var p = mapToItem(null, mouse.x, mouse.y); root.sim.dragTo(5, p.x, p.y) } }
                onReleased: mouse => { var p = mapToItem(null, mouse.x, mouse.y); root.sim.endDrag(5, p.x, p.y) }
            }
        }

        Item {
            id: hit6
            readonly property vector4d s: root.sim ? root.sim.sa6 : Qt.vector4d(-900, -900, 0, -1)
            readonly property bool mine: s.w === 1 || s.w === 2
            width: mine ? s.z * 0.85 : 0
            height: mine ? s.z * 0.5 : 0
            x: s.x - width / 2
            y: s.y - height / 2
            MouseArea {
                anchors.fill: parent
                enabled: hit6.mine
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onPressed: mouse => { var p = mapToItem(null, mouse.x, mouse.y); root.sim.beginDrag(6, p.x, p.y) }
                onPositionChanged: mouse => { if (pressed) { var p = mapToItem(null, mouse.x, mouse.y); root.sim.dragTo(6, p.x, p.y) } }
                onReleased: mouse => { var p = mapToItem(null, mouse.x, mouse.y); root.sim.endDrag(6, p.x, p.y) }
            }
        }

        Item {
            id: hit7
            readonly property vector4d s: root.sim ? root.sim.sa7 : Qt.vector4d(-900, -900, 0, -1)
            readonly property bool mine: s.w === 1 || s.w === 2
            width: mine ? s.z * 0.85 : 0
            height: mine ? s.z * 0.5 : 0
            x: s.x - width / 2
            y: s.y - height / 2
            MouseArea {
                anchors.fill: parent
                enabled: hit7.mine
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onPressed: mouse => { var p = mapToItem(null, mouse.x, mouse.y); root.sim.beginDrag(7, p.x, p.y) }
                onPositionChanged: mouse => { if (pressed) { var p = mapToItem(null, mouse.x, mouse.y); root.sim.dragTo(7, p.x, p.y) } }
                onReleased: mouse => { var p = mapToItem(null, mouse.x, mouse.y); root.sim.endDrag(7, p.x, p.y) }
            }
        }
    }
}

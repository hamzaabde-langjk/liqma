import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs

Rectangle {
    id: workspace_cell
    property alias text: workspace_label.text
    property int workspaceId
    property int prevWorkspaceId
    property int gap: 20
    property int font_size: 10

    color: "transparent"
    height: Config.barHeight

    property int activeWsId: (Hyprland.focusedMonitor && Hyprland.focusedMonitor.activeWorkspace) ? Hyprland.focusedMonitor.activeWorkspace.id : -1
    width: activeWsId === workspace_cell.workspaceId ? workspace_label.implicitWidth : 0

    Behavior on width { PropertyAnimation { duration: 1000; easing.type: Easing.OutQuint } }

    TextMetrics {
        id: txtMeter
        font.family: "Courier"
        font.pixelSize: font_size
        font.bold: true
        text: workspace_label.text
    }

    Connections {
        target: Hyprland.focusedMonitor
        function onActiveWorkspaceChanged() {
            if (Hyprland.focusedMonitor && Hyprland.focusedMonitor.activeWorkspace) {
                workspace_label.handleWorkspaceChange()
            }
        }
    }

    Text {
        id: workspace_label
        color: Colors.cPrimary
        font: txtMeter.font
        width: parent.width
        clip: true
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        function handleWorkspaceChange() {
            if (!Hyprland.focusedMonitor || !Hyprland.focusedMonitor.activeWorkspace) return;
            let currentWorkspace = Hyprland.focusedMonitor.activeWorkspace.id
            anchors.leftMargin = 0
            anchors.rightMargin = 0

            if (workspaceId == workspace_cell.prevWorkspaceId) {
                if (currentWorkspace > workspace_cell.prevWorkspaceId) anchors.rightMargin = gap
                else anchors.leftMargin = gap
            }

            if (currentWorkspace == workspaceId) {
                horizontalAlignment = currentWorkspace > workspace_cell.prevWorkspaceId ? Text.AlignRight : Text.AlignLeft
            } else if (currentWorkspace > workspaceId) {
                horizontalAlignment = Text.AlignLeft
            } else {
                horizontalAlignment = Text.AlignRight
            }
            workspace_cell.prevWorkspaceId = currentWorkspace
        }

        Component.onCompleted: {
            var names = ["One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten"]
            text = (workspaceId >= 1 && workspaceId <= 10) ? names[workspaceId - 1] : workspaceId.toString()
        }
    }
}

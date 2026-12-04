import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

import qs

Item {
    id: workspaceRoot

    property vector2d mousePos: Qt.vector2d(-1000, -1000)
    property real waterTime: 0.0

    implicitWidth: workspaceOriginal.width
    implicitHeight: Config.barHeight
    width: workspaceOriginal.width
    height: Config.barHeight

    Item {
        id: workspaceOriginal
        width: workspaceRow.implicitWidth + 20
        height: Config.barHeight
        anchors.centerIn: parent
        opacity: 0

        property int cell_font_size: 30

        Instantiator {
            model: 11
            onObjectAdded: (index, cell) => {
                workspaceRow.data.push(cell)
            }
            delegate: WorkspaceCell {
                readonly property int index: model.index
                workspaceId: index
                prevWorkspaceId: index - 1
                font_size: workspaceOriginal.cell_font_size
            }
        }

        Row {
            id: workspaceRow
            spacing: 10
            anchors.centerIn: parent
        }
    }

    ShaderEffectSource {
        id: workspaceSource
        sourceItem: workspaceOriginal
        hideSource: true
        live: true
        width: workspaceOriginal.width
        height: workspaceOriginal.height
        anchors.centerIn: parent
        smooth: false
        mipmap: false
        recursive: false
        clip: true
    }

    ClockWater {
        id: waterEffect
        width: workspaceSource.width
        height: workspaceSource.height
        anchors.centerIn: parent
        source: workspaceSource
        time: workspaceRoot.waterTime
        resolution: Qt.vector2d(width, height)
        mousePos: Qt.vector2d(
            workspaceRoot.mousePos.x - workspaceSource.mapToItem(null, 0, 0).x,
            workspaceRoot.mousePos.y
        )
        influence: 1.0
    }
}

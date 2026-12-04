import QtQuick
import Quickshell

ShaderEffect {
    id: workspaceWater
    property real time: 0.0
    property vector2d resolution: Qt.vector2d(width, height)
    property vector2d mousePos: Qt.vector2d(-1000, -1000)
    property real influence: 1.0
    property variant source: null
    fragmentShader: Qt.resolvedUrl("WorkspaceWater.frag.qsb")
}

import QtQuick

ShaderEffect {
    id: shader

    property real time: 0.0
    property real barH: 80
    property real isDragging: 0.0
    property vector2d resolution: Qt.vector2d(width, height)
    property vector2d mousePos: Qt.vector2d(-1000, -1000)
    property vector2d mouseVelocity: Qt.vector2d(0, 0)
    property vector4d blob: Qt.vector4d(-1000, -1000, 0, 0)
    property vector4d neckA: Qt.vector4d(-1000, -1000, 0, 0)
    property vector4d neckB: Qt.vector4d(-1000, -1000, 0, 0)
    property vector4d splash: Qt.vector4d(0, -100, 0, 0)
    property variant audio
    property real hueShift: 0.0
    property real hueAmount: 0.0
    property real flipV: 0.0
    property real audioOn: 1.0

    fragmentShader: Qt.resolvedUrl("SlimeShader.frag.qsb")
}

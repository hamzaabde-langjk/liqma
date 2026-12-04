import QtQuick

// Draws the free and the held fish (screen coordinates) inside any window.
// origin = where this item's top-left corner is on the screen.
ShaderEffect {
    id: root
    property var sim
    property vector2d origin: Qt.vector2d(0, 0)
    property vector2d resolution: Qt.vector2d(width, height)
    property vector4d ga0: sim ? sim.ga0 : Qt.vector4d(-900, -900, 0, 10)
    property vector4d gb0: sim ? sim.gb0 : Qt.vector4d(0, 0, 1, 1)
    property vector4d ga1: sim ? sim.ga1 : Qt.vector4d(-900, -900, 0, 10)
    property vector4d gb1: sim ? sim.gb1 : Qt.vector4d(0, 0, 1, 1)
    property vector4d ga2: sim ? sim.ga2 : Qt.vector4d(-900, -900, 0, 10)
    property vector4d gb2: sim ? sim.gb2 : Qt.vector4d(0, 0, 1, 1)
    property vector4d ga3: sim ? sim.ga3 : Qt.vector4d(-900, -900, 0, 10)
    property vector4d gb3: sim ? sim.gb3 : Qt.vector4d(0, 0, 1, 1)
    property vector4d ga4: sim ? sim.ga4 : Qt.vector4d(-900, -900, 0, 10)
    property vector4d gb4: sim ? sim.gb4 : Qt.vector4d(0, 0, 1, 1)
    property vector4d ga5: sim ? sim.ga5 : Qt.vector4d(-900, -900, 0, 10)
    property vector4d gb5: sim ? sim.gb5 : Qt.vector4d(0, 0, 1, 1)
    property vector4d ga6: sim ? sim.ga6 : Qt.vector4d(-900, -900, 0, 10)
    property vector4d gb6: sim ? sim.gb6 : Qt.vector4d(0, 0, 1, 1)
    property vector4d ga7: sim ? sim.ga7 : Qt.vector4d(-900, -900, 0, 10)
    property vector4d gb7: sim ? sim.gb7 : Qt.vector4d(0, 0, 1, 1)

    visible: sim ? sim.anyOut : false
    fragmentShader: Qt.resolvedUrl("FishLayer.frag.qsb")
}

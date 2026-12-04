import QtQuick
import Quickshell

ShaderEffect {
    id: shader
    
    property real time: 0.0
    property vector2d resolution: Qt.vector2d(1920, 100)
    property vector2d mousePos: Qt.vector2d(960, 50)
    property real mouseInfluence: 0.0
    property vector2d dragOffset: Qt.vector2d(0, 0)
    property real waveAmp: 1.0
    
    fragmentShader: "root:/components/LiquidBarShader.frag.qsb"
}

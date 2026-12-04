import QtQuick
import Quickshell
import Quickshell.Io

ShaderEffect {
    id: barDrip
    
    property real time: 0.0
    property vector2d resolution: Qt.vector2d(width, height)
    property real barHeight: 60.0   // ← اضبطها حسب ارتفاع شريطك
    property real dripCount: 8.0
    property real gravity: 1.2
    
    Timer {
        interval: 16
        running: true
        repeat: true
        onTriggered: {
            barDrip.time += 0.016
        }
    }
    
    fragmentShader: "root:/components/BarDrip.frag.qsb"
}

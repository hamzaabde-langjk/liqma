import QtQuick
import Quickshell
import Quickshell.Io

ShaderEffect {
    id: waterDrip
    
    property real time: 0.0
    property vector2d resolution: Qt.vector2d(width, height)
    property real dripCount: 8.0
    property real gravity: 1.5
    
    Timer {
        interval: 16
        running: true
        repeat: true
        onTriggered: {
            waterDrip.time += 0.016
        }
    }
    
    // ✅ مسار مطلق - لن يهم أين يُستخدم
    fragmentShader: "root:/components/WaterDrip.frag.qsb"
}

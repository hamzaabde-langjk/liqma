import QtQuick
import Quickshell
import Quickshell.Io

// مكون تأثير سائل حقيقي
ShaderEffect {
    id: liquidEffect
    
    // خصائص قابلة للتخصيص
    property real time: 0.0
    property point mousePos: Qt.point(width / 2, height / 2)
    property vector2d resolution: Qt.vector2d(width, height)
    property real blobRadius: 80.0
    property real threshold: 1.2
    property real animationSpeed: 1.0
    
    // تحديث الوقت باستمرار
    NumberAnimation on time {
        from: 0
        to: 1000
        duration: 1000000
        loops: Animation.Infinite
        running: true
    }
    
    // تتبع الماوس
    Process {
        id: cursorTracker
        running: true
        command: ["hyprctl", "cursorpos"]
        stdout: SplitParser {
            onRead: data => {
                var pos = data.trim().split(/[,x\s]+/)
                if (pos.length >= 2) {
                    liquidEffect.mousePos = Qt.point(parseInt(pos[0]), parseInt(pos[1]))
                }
            }
        }
    }
    
    Timer {
        interval: 16 // ~60 FPS
        running: true
        repeat: true
        onTriggered: {
            cursorTracker.running = false
            cursorTracker.running = true
        }
    }
    
    fragmentShader: "LiquidEffect.frag.qsb"
}

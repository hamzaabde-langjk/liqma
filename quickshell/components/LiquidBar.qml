import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

import qs
import qs.components as Components
import qs.components.bar as Bar

PanelWindow {
    id: liquidBar
    
    // ===== إعدادات النافذة =====
    width: parent ? parent.width : 1920
    height: 100                    // ارتفاع الشريط الكلي
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.exclusionMode: ExclusionMode.Normal
    
    anchors {
        top: true
        left: true
        right: true
    }
    
    // ===== خصائص السحب =====
    property real mouseInfluence: 0.0
    property vector2d mousePos: Qt.vector2d(width / 2, 0)
    property vector2d dragOffset: Qt.vector2d(0, 0)
    property vector2d dragStart: Qt.vector2d(0, 0)
    property bool dragging: false
    property real time: 0.0
    
    // ===== المؤقت =====
    Timer {
        interval: 16
        running: true
        repeat: true
        onTriggered: {
            liquidBar.time += 0.016
            // عودة تدريجية للسحب
            if (!liquidBar.dragging) {
                liquidBar.dragOffset = Qt.vector2d(
                    liquidBar.dragOffset.x * 0.9,
                    liquidBar.dragOffset.y * 0.9
                )
                liquidBar.mouseInfluence *= 0.92
            }
        }
    }
    
    // ===== Shader الماء =====
    Components.LiquidBarShader {
        id: waterShader
        anchors.fill: parent
        
        time: liquidBar.time
        resolution: Qt.vector2d(liquidBar.width, liquidBar.height)
        mousePos: liquidBar.mousePos
        mouseInfluence: liquidBar.mouseInfluence
        dragOffset: liquidBar.dragOffset
        waveAmp: 1.0
    }
    
    // ===== منطقة تفاعل الماوس =====
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        
        onPressed: (mouse) => {
            liquidBar.dragging = true
            liquidBar.dragStart = Qt.vector2d(mouse.x, mouse.y)
            liquidBar.mouseInfluence = 1.0
            liquidBar.mousePos = Qt.vector2d(mouse.x, mouse.y)
        }
        
        onPositionChanged: (mouse) => {
            liquidBar.mousePos = Qt.vector2d(mouse.x, mouse.y)
            
            if (liquidBar.dragging) {
                var dx = mouse.x - liquidBar.dragStart.x
                var dy = mouse.y - liquidBar.dragStart.y
                
                // إزاحة السائل
                liquidBar.dragOffset = Qt.vector2d(dx * 0.5, dy * 0.5)
                liquidBar.mouseInfluence = 1.0
            } else {
                liquidBar.mouseInfluence = 0.5
            }
        }
        
        onReleased: (mouse) => {
            liquidBar.dragging = false
            // السائل يرتد
        }
        
        onExited: {
            liquidBar.mouseInfluence = 0.0
        }
    }
    
    // ===== محتوى الشريط (فوق الماء) =====
    Item {
        anchors.fill: parent
        anchors.topMargin: 10
        anchors.bottomMargin: 30   // اترك مساحة للماء
        z: 100
        
        Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 20
            spacing: 20
            
            Bar.Workspace {}
        }
        
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.rightMargin: 20
            
            Bar.Clock {}
        }
    }
}i

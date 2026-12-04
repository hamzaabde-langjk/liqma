import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

import qs
import qs.components as Components

PanelWindow {
    id: slimeDrips
    
    // ===== إعدادات =====
    height: 200                       // مساحة القطرات تحت الشريط
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    // ✅ المفتاح: لا يلتقط الماوس
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    
    anchors {
        top: true
        left: true
        right: true
    }
    // إزاحة تحت الشريط
    margins.top: Config.barHeight
    
    // ===== حالة =====
    property real time: 0.0
    
    Timer {
        interval: 16
        running: true
        repeat: true
        onTriggered: slimeDrips.time += 0.016
    }
    
    // ===== Shader القطرات =====
    Components.SlimeShader {
        anchors.fill: parent
        time: slimeDrips.time
        resolution: Qt.vector2d(slimeDrips.width, slimeDrips.height)
        mousePos: Qt.vector2d(-1, -1)
        mouseInfluence: 0.5
        dripPhase: 1.0
        dripCount: 10.0
        baseColor: Colors.cSurface
        edgeColor: Colors.cPrimary
    }
}

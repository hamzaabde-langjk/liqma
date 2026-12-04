import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import QtMultimedia

import qs

Rectangle {
    id: backgroundRoot
    height: Hyprland.focusedMonitor.height
    width: Hyprland.focusedMonitor.width

    color: Colors.cSurface ?? "black"

    // فيديو الخلفية
    Video {
        id: wallpaper
        source: Config.wallpaperImage
        muted: true
        autoPlay: true
        loops: MediaPlayer.Infinite
        fillMode: VideoOutput.Stretch

        property int sourceHeight: wallpaper.metaData.value(27).height
        property int sourceWidth: wallpaper.metaData.value(27).width
        property real height_scale: sourceHeight / Hyprland.focusedMonitor.height
        height: sourceHeight / height_scale
        width: sourceWidth / height_scale

        property int extraWidth: wallpaper.width - Hyprland.focusedMonitor.width
        property int wallpaper_x: - (Hyprland.focusedMonitor.activeWorkspace.id - 1) * extraWidth / 9

        x: wallpaper_x

        Behavior on x {
            NumberAnimation {
                duration: 570
                easing.bezierCurve: [0.23, 1, 0.61, 1, 1, 1]
                easing.type: Easing.BezierSpline
            }
        }
    }

    // طبقة تأثير الماء
    LiquidEffect {
        id: waterEffect
        anchors.fill: parent
        
        // إعدادات خاصة للخلفية
        blobRadius: 100
        threshold: 0.8
        animationSpeed: 0.5
        
        // تأثير خفيف على الخلفية
        opacity: 0.4
        
        // تتبع الماوس
        Process {
            id: cursorpos
            running: true
            command: ["hyprctl", "cursorpos"]
            stdout: SplitParser {
                onRead: data => {
                    var pos = data.split(" ")
                    if (pos.length >= 2) {
                        waterEffect.mousePos = Qt.point(parseInt(pos[0]), parseInt(pos[1]))
                    }
                }
            }
        }
        
        Timer {
            interval: 16
            running: true
            repeat: true
            onTriggered: {
                cursorpos.running = false
                cursorpos.running = true
            }
        }
    }
}

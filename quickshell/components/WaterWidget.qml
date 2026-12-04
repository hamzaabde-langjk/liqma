import QtQuick
import Quickshell

// مكوّن يلتف حول أي widget ويجعله يتفاعل مع الماء
Item {
    id: waterWidget
    
    // ✅ المحتوى (Clock, MusicLine, ...)
    default property alias content: container.data
    
    // ✅ موقع الماوس (يمرره SlimeBar)
    property vector2d mousePos: Qt.vector2d(-1000, -1000)
    property real time: 0.0
    
    // ✅ شدة التأثير
    property real waveStrength: 8.0       // بكسل — مدى الإزاحة
    property real bobbingStrength: 3.0     // بكسل — التمايل الرأسي
    
    // ✅ حجم المكوّن (من المحتوى)
    implicitWidth: container.implicitWidth
    implicitHeight: container.implicitHeight
    
    // ====== حساب الإزاحة بناءً على الماوس ======
    readonly property real dx: {
        if (mousePos.x < -500) return 0
        
        var centerX = x + width / 2
        var centerY = y + height / 2
        var d = Math.sqrt(Math.pow(centerX - mousePos.x, 2) + 
                          Math.pow(centerY - mousePos.y, 2))
        
        // موجة تتبع الماوس (تخمد مع المسافة)
        var influence = Math.exp(-d * 0.015)
        var wave = Math.sin(d * 0.1 - time * 6.0) * influence
        
        return wave * waveStrength
    }
    
    readonly property real dy: {
        if (mousePos.x < -500) return 0
        
        var centerX = x + width / 2
        var centerY = y + height / 2
        var d = Math.sqrt(Math.pow(centerX - mousePos.x, 2) + 
                          Math.pow(centerY - mousePos.y, 2))
        
        // تمايل رأسي (bobbing)
        var influence = Math.exp(-d * 0.02)
        var bob = Math.sin(time * 3.0 + centerX * 0.01) * influence
        
        return bob * bobbingStrength
    }
    
    // ====== المحتوى ======
    Item {
        id: container
        anchors.centerIn: parent
        width: childrenRect.width
        height: childrenRect.height
        
        // ✅ الإزاحة بسلاسة
        x: waterWidget.dx
        y: waterWidget.dy
        
        Behavior on x {
            NumberAnimation { duration: 100; easing.type: Easing.OutQuad }
        }
        Behavior on y {
            NumberAnimation { duration: 100; easing.type: Easing.OutQuad }
        }
    }
}

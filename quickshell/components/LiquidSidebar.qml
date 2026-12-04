import QtQuick
import Quickshell
import Quickshell.Io
import qs

Rectangle {
    id: sidebar
    
    // ✅ حجم واضح
    width: 300
    height: 400
    
    // ✅ موقع ثابت على اليمين
    anchors.top: parent.top
    anchors.right: parent.right
    anchors.topMargin: 100
    anchors.rightMargin: 20
    
    // ✅ لون صريح جداً
    color: "red"
    border.color: "yellow"
    border.width: 4
    
    // ✅ في الأعلى دائماً
    z: 99999
    
    Text {
        anchors.centerIn: parent
        text: "SIDEBAR TEST"
        color: "white"
        font.pixelSize: 24
        font.bold: true
    }
}

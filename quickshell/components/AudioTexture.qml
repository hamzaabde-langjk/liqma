import QtQuick
import qs as Shell

// 64x1 texture, one pixel per cava bar. Use:  property variant audio: tex.texture
Item {
    id: root
    width: 0
    height: 0
    readonly property var texture: src

    Item {
        id: strip
        width: Shell.Cava.bars
        height: 1
        Repeater {
            model: Shell.Cava.bars
            Rectangle {
                x: index
                width: 1
                height: 1
                property real v: Shell.Cava.values.length > index ? Shell.Cava.values[index] : 0
                color: Qt.rgba(v, v, v, 1)
            }
        }
    }

    ShaderEffectSource {
        id: src
        sourceItem: strip
        textureSize: Qt.size(Shell.Cava.bars, 1)
        smooth: true
        live: true
        visible: false
        hideSource: true
    }
}

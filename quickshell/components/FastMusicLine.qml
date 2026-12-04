import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick.Shapes

import qs
import qs.components as Components

Item {
    id: musicRoot

    property vector2d mousePos: Qt.vector2d(-1000, -1000)
    property real waterTime: 0.0

    implicitWidth: 250
    implicitHeight: Config.barHeight
    width: 250
    height: Config.barHeight

    Rectangle {
        id: musicOriginal
        width: 250
        height: Config.barHeight
        color: "transparent"
        anchors.centerIn: parent
        opacity: 0

        property int segments: 10
        property int curveWidth: 250
        property int curveHeight: Config.barHeight/2
        property double curveSpill: 1.5
        property variant cavaData: [0,0,0,0,0,0,0,0,0,0]

        Process {
            id: cava
            running: true
            command: ["/home/hamza/Downloads/zephyr/quickshell/scripts/cava.sh", 10]
            stdout: SplitParser {
                onRead: data => {
                    var bars = data.split(";");
                    bars.pop();
                    musicOriginal.cavaData = bars.map(function(bar) { return parseFloat(bar)/1000; });
                }
            }
        }

        Shape {
            id: musicLine
            width: parent.width
            height: parent.height
            anchors.centerIn: parent
            preferredRendererType: Shape.CurveRenderer

            Instantiator {
                model: musicOriginal.segments
                onObjectAdded: (index, cubicPath) => {
                    cubicPath.strokeColor1 = Qt.binding(() => Colors.cPrimary);
                    cubicPath.strokeColor2 = Qt.binding(() => Colors.cTertiary);
                    cubicPath.segments = musicOriginal.segments;
                    cubicPath.curveHeight = musicOriginal.curveHeight;
                    cubicPath.curveWidth = musicOriginal.curveWidth;
                    musicLine.data.push(cubicPath)
                }
                delegate: ShapePath {
                    readonly property int index: model.index
                    property color strokeColor1: "white"
                    property color strokeColor2: "black"
                    property int segments: 100
                    property int curveHeight: 100
                    property int curveWidth: 200

                    function color_mix(c1, c2, w) {
                        var ww = w * 2 - 1
                        var w1 = (ww/2) + 0.5
                        var w2 = 1 - w1
                        return Qt.rgba(
                            c1.r * w1 + c2.r * w2,
                            c1.g * w1 + c2.g * w2,
                            c1.b * w1 + c2.b * w2,
                            c1.a * w1 + c2.a * w2
                        )
                    }

                    strokeWidth: 6 - 2 * musicOriginal.cavaData[index]
                    strokeColor: (index % 2 == 0
                        ? Qt.darker(color_mix(strokeColor1, strokeColor2, index/segments), 1.5)
                        : color_mix(strokeColor1, strokeColor2, index/segments))
                    fillColor: "transparent"
                    startX: 0
                    startY: parent.height / 2
                    pathHints: ShapePath.PathQuadratic

                    PathCubic {
                        x: curveWidth
                        y: parent.height / 2
                        control1X: (index > segments/2
                            ? index - 1 + musicOriginal.cavaData[index] * musicOriginal.curveSpill
                            : index - 1 - musicOriginal.cavaData[index] * musicOriginal.curveSpill) * curveWidth / segments
                        control1Y: parent.height / 2 + (index < segments/4 || index > segments*3/4
                            ? -(curveHeight) * musicOriginal.cavaData[index]
                            : (curveHeight) * musicOriginal.cavaData[index])
                        control2X: curveWidth
                        control2Y: parent.height / 2
                    }
                }
            }
        }
    }

    ShaderEffectSource {
        id: musicSource
        sourceItem: musicOriginal
        hideSource: true
        live: true
        width: musicOriginal.width
        height: musicOriginal.height
        anchors.centerIn: parent
        smooth: false
        mipmap: false
        recursive: false
        clip: true
    }

    Components.MusicWater {
        id: waterEffect
        width: musicSource.width
        height: musicSource.height
        anchors.centerIn: parent
        source: musicSource
        time: musicRoot.waterTime
        resolution: Qt.vector2d(width, height)
        mousePos: Qt.vector2d(
            musicRoot.mousePos.x - musicSource.mapToItem(null, 0, 0).x,
            musicRoot.mousePos.y
        )
        influence: 1.0
    }
}

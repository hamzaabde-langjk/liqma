import QtQuick
import Quickshell
import QtQuick.Shapes
import qs
import qs.components as Components

Item {
    id: separatorRoot

    property vector2d mousePos: Qt.vector2d(-1000, -1000)
    property real waterTime: 0.0

    implicitHeight: Config.barHeight

    Item {
        id: separatorOriginal
        width: separatorRoot.width
        height: Config.barHeight
        opacity: 0

        Shape {
            id: seperatorLine
            width: parent.width
            height: parent.height
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: Colors.cPrimary
                fillColor: "transparent"
                strokeWidth: 6
                startX: 0
                startY: parent.height/2
                PathLine {
                    x: parent.width
                    y: parent.height/2
                }
            }

            ShapePath {
                strokeColor: "transparent"
                fillColor: Colors.cPrimary
                startX: 0
                startY: parent.height/2
                PathAngleArc {
                    centerX: 0
                    centerY: parent.height/2
                    radiusX: 6
                    radiusY: 6
                    startAngle: 0
                    sweepAngle: 360
                }
            }

            ShapePath {
                strokeColor: "transparent"
                fillColor: Colors.cTertiary
                startX: 0
                startY: parent.height/2
                PathAngleArc {
                    centerX: parent.width
                    centerY: parent.height/2
                    radiusX: 6
                    radiusY: 6
                    startAngle: 0
                    sweepAngle: 360
                }
            }
        }
    }

    ShaderEffectSource {
        id: separatorSource
        sourceItem: separatorOriginal
        hideSource: true
        live: true
        width: separatorOriginal.width
        height: separatorOriginal.height
        anchors.centerIn: parent
        smooth: false
        mipmap: false
        recursive: false
        clip: true
    }

    Components.SeparatorWater {
        id: waterEffect
        width: separatorSource.width
        height: separatorSource.height
        anchors.centerIn: parent
        source: separatorSource
        time: separatorRoot.waterTime
        resolution: Qt.vector2d(width, height)
        mousePos: Qt.vector2d(
            separatorRoot.mousePos.x - separatorSource.mapToItem(null, 0, 0).x,
            separatorRoot.mousePos.y
        )
        influence: 1.0
    }
}

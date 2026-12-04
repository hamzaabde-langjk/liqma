import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs

PanelWindow {
    id: root
    exclusiveZone: 0
    
    width: Quickshell.primaryScreen ? Quickshell.primaryScreen.geometry.width : 1920
    height: Quickshell.primaryScreen ? Quickshell.primaryScreen.geometry.height : 1080
    
    property var themes: ["Solitude", "Coppernight", "Cyberblue", "Catppuccin", "Ado", "Forest", "Light", "Vbox"]
    property int currentIndex: 0
    property real itemWidth: 350
    property real itemHeight: 500
    property real radius: 700
    property real rotationY: 0
    
    signal themeSelected(int index)
    signal requestClose() // Renamed from 'closed' to avoid QML conflict
    
    Rectangle {
        anchors.fill: parent
        color: "#0a0a0f"
    }
    
    ShaderEffect {
        id: shader
        anchors.fill: parent
        property real time: 0
        property real rotation: root.rotationY * Math.PI / 180
        
        FrameAnimation {
            running: true
            onTriggered: shader.time += 0.016
        }
        
        fragmentShader: `
            #version 440
            layout(location = 0) in vec2 qt_TexCoord0;
            layout(location = 0) out vec4 fragColor;
            layout(std140, binding = 0) uniform buf {
                mat4 qt_Matrix;
                float qt_Opacity;
                float time;
                float rotation;
            };
            void main() {
                vec2 uv = qt_TexCoord0;
                vec2 gridUV = uv * 10.0;
                vec2 grid = abs(fract(gridUV - 0.5) - 0.5) / fwidth(gridUV);
                float line = min(grid.x, grid.y);
                float gridPattern = 1.0 - smoothstep(0.0, 1.0, line);
                float perspective = 1.0 / (1.0 + uv.y * 0.5);
                vec3 gridColor = vec3(0.2, 0.4, 0.8) * gridPattern * perspective * 0.3;
                float wave = sin(uv.x * 20.0 + time) * 0.5 + 0.5;
                wave *= sin(uv.y * 15.0 + time * 0.7) * 0.5 + 0.5;
                vec3 waveColor = vec3(0.4, 0.2, 0.8) * wave * 0.2;
                fragColor = vec4(gridColor + waveColor, qt_Opacity * 0.5);
            }
        `
    }
    
    Item {
        anchors.centerIn: parent
        width: root.width
        height: root.height
        
        Repeater {
            model: root.themes.length
            delegate: Item {
                id: themeItem
                property int index: modelData
                property real angle: (index - root.currentIndex) * (360.0 / root.themes.length)
                property real radian: angle * Math.PI / 180.0
                
                width: root.itemWidth
                height: root.itemHeight
                
                property real x3D: Math.sin(radian) * root.radius
                property real z3D: Math.cos(radian) * root.radius - root.radius
                
                x: parent.width / 2 - width / 2 + x3D * 0.5
                y: parent.height / 2 - height / 2
                z: z3D
                
                scale: 1.0 + z3D / 2000.0
                opacity: 0.3 + 0.7 * Math.max(0.0, (1000.0 + z3D) / 1000.0)
                rotation: -root.rotationY
                visible: (z3D > -500)
                
                Rectangle {
                    anchors.fill: parent
                    radius: 15
                    color: "#1a1a2e"
                    border.color: index === root.currentIndex ? "#ff6b9d" : "#4a4a6a"
                    border.width: index === root.currentIndex ? 3 : 2
                    
                    layer.enabled: true
                    layer.effect: ShaderEffect {
                        property real itemAngle: themeItem.angle
                        property real itemZ: themeItem.z3D
                        fragmentShader: `
                            #version 440
                            layout(location = 0) in vec2 qt_TexCoord0;
                            layout(location = 0) out vec4 fragColor;
                            layout(std140, binding = 0) uniform buf {
                                mat4 qt_Matrix;
                                float qt_Opacity;
                                float time;
                                float itemAngle;
                                float itemZ;
                            };
                            void main() {
                                vec2 uv = qt_TexCoord0;
                                float lightAngle = 45.0 * 3.14159 / 180.0;
                                vec3 lightDir = vec3(cos(lightAngle), sin(lightAngle), 0.5);
                                float rotRad = itemAngle * 3.14159 / 180.0;
                                vec3 normal = vec3(sin(rotRad), 0.0, cos(rotRad));
                                float diff = max(dot(normal, lightDir), 0.0) * 0.5;
                                vec3 viewDir = vec3(0.0, 0.0, 1.0);
                                vec3 reflectDir = reflect(-lightDir, normal);
                                float spec = pow(max(dot(viewDir, reflectDir), 0.0), 32.0) * 0.3;
                                float edgeGlow = 0.0;
                                if (itemZ > -200.0) {
                                    vec2 center = vec2(0.5);
                                    float dist = distance(uv, center);
                                    edgeGlow = smoothstep(0.4, 0.5, 1.0 - dist) * 0.5;
                                }
                                vec3 baseColor = vec3(0.1, 0.1, 0.18);
                                vec3 finalColor = baseColor * (1.0 + diff + spec + edgeGlow);
                                fragColor = vec4(finalColor, qt_Opacity);
                            }
                        `
                    }
                    
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 10
                        radius: 10
                        color: index % 2 === 0 ? "#2d2d44" : "#3d3d5c"
                        
                        Text {
                            anchors.bottom: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottomMargin: 20
                            text: root.themes[index] || "Theme " + (index + 1)
                            font.pixelSize: 24
                            font.bold: true
                            color: themeItem.z3D > -200 ? "#ffffff" : "#888888"
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }
                }
                
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.currentIndex = index
                        root.themeSelected(index)
                    }
                }
            }
        }
    }
    
    Rectangle {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: 40
        width: 300
        height: 60
        radius: 30
        color: "#1a1a2e"
        opacity: 0.9
        
        RowLayout {
            anchors.centerIn: parent
            spacing: 20
            
            Rectangle {
                width: 40; height: 40; radius: 20; color: "#4a4a6a"
                Text { anchors.centerIn: parent; text: "<"; color: "white"; font.pixelSize: 20 }
                MouseArea { anchors.fill: parent; onClicked: root.currentIndex = (root.currentIndex - 1 + root.themes.length) % root.themes.length }
            }
            
            Text {
                Layout.alignment: Qt.AlignVCenter
                text: (root.currentIndex + 1) + " / " + root.themes.length
                font.pixelSize: 18
                color: "#ffffff"
            }
            
            Rectangle {
                width: 40; height: 40; radius: 20; color: "#4a4a6a"
                Text { anchors.centerIn: parent; text: ">"; color: "white"; font.pixelSize: 20 }
                MouseArea { anchors.fill: parent; onClicked: root.currentIndex = (root.currentIndex + 1) % root.themes.length }
            }
        }
    }
    
    Shortcut { sequence: "Left"; onActivated: root.currentIndex = (root.currentIndex - 1 + root.themes.length) % root.themes.length }
    Shortcut { sequence: "Right"; onActivated: root.currentIndex = (root.currentIndex + 1) % root.themes.length }
    Shortcut { sequence: "Escape"; onActivated: root.requestClose() }
}

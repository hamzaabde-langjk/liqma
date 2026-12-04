import QtQuick
import QtQuick.Controls
import Quickshell
import qs

PanelWindow {
    id: root
    exclusiveZone: 0
    
    // Safe screen size binding with fallback
    width: Quickshell.primaryScreen ? Quickshell.primaryScreen.geometry.width : 1920
    height: Quickshell.primaryScreen ? Quickshell.primaryScreen.geometry.height : 1080
    
    property bool animated: true
    property real particleCount: 100
    property color primaryGlow: "#ff6b9d"
    property color secondaryGlow: "#c44569"
    
    Rectangle {
        anchors.fill: parent
        color: "#0a0a0f"
    }
    
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#1a0b2e" }
            GradientStop { position: 0.5; color: "#2d1b4e" }
            GradientStop { position: 1.0; color: "#0f0f1e" }
        }
    }
    
    ShaderEffect {
        id: shader
        anchors.fill: parent
        property real time: 0
        property real speed: 0.5
        property color glowColor: root.primaryGlow
        property color secondaryColor: root.secondaryGlow
        
        FrameAnimation {
            running: root.animated
            onTriggered: shader.time += 0.016 * shader.speed
        }
        
        fragmentShader: Qt.resolvedUrl("AnimeBackground.frag.qsb")
    }
    
    Repeater {
        model: root.particleCount
        delegate: Rectangle {
            id: particle
            property real angle: Math.random() * Math.PI * 2
            property real distance: Math.random() * Math.max(root.width, root.height) * 0.6
            property real speed: 0.0003 + Math.random() * 0.0008
            property real size: 1 + Math.random() * 3
            property real pulsePhase: Math.random() * Math.PI * 2
            
            width: particle.size
            height: particle.size
            radius: particle.size / 2
            
            x: root.width / 2 + Math.cos(particle.angle + Date.now() * particle.speed) * particle.distance * 0.5
            y: root.height / 2 + Math.sin(particle.angle + Date.now() * particle.speed) * particle.distance * 0.3
            
            color: Qt.rgba(
                (index % 3 === 0) ? 1.0 : 0.6,
                (index % 3 === 1) ? 0.4 : 0.8,
                1.0,
                0.3 + 0.3 * Math.sin(Date.now() * 0.002 + particle.pulsePhase)
            )
            
            Timer {
                interval: 50
                running: root.animated
                repeat: true
                onTriggered: {
                    particle.x = root.width / 2 + Math.cos(particle.angle + Date.now() * particle.speed) * particle.distance * 0.5
                    particle.y = root.height / 2 + Math.sin(particle.angle + Date.now() * particle.speed) * particle.distance * 0.3
                }
            }
        }
    }
    
    Rectangle {
        anchors.centerIn: parent
        width: 400
        height: 300
        radius: 20
        color: "transparent"
        
        layer.enabled: true
        layer.effect: ShaderEffect {
            property real time: shader.time
            fragmentShader: `
                #version 440
                layout(location = 0) in vec2 qt_TexCoord0;
                layout(location = 0) out vec4 fragColor;
                layout(std140, binding = 0) uniform buf {
                    mat4 qt_Matrix;
                    float qt_Opacity;
                    float time;
                };
                void main() {
                    vec2 uv = qt_TexCoord0;
                    vec2 center = vec2(0.5);
                    float dist = distance(uv, center);
                    float glow = 1.0 - smoothstep(0.2, 0.5, dist);
                    float pulse = 0.8 + 0.2 * sin(time * 2.0);
                    vec3 bookColor = vec3(1.0, 0.63, 0.48) * glow * pulse;
                    float alpha = glow * 0.6 * qt_Opacity;
                    fragColor = vec4(bookColor * alpha, alpha);
                }
            `
        }
    }
}

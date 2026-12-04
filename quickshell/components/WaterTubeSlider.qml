import QtQuick
import Quickshell

Item {
    id: root
    property real value: 0.5
    property string label: ""
    property color color: "#4a90d9"
    signal userSet(real v)

    property real displayValue: value
    property real time: 0.0
    property real rippleAge: -1.0
    property real rippleX: 0.5

    Behavior on displayValue {
        SpringAnimation { spring: 180; damping: 15; mass: 1.0 }
    }

    // Animation timer
    NumberAnimation on time {
        from: 0; to: 1000; duration: 100000; running: true; loops: Animation.Infinite
    }

    // Water tube background
    Rectangle {
        anchors.fill: parent
        radius: 8
        color: "#10203060"
        border.color: Qt.rgba(color.r, color.g, color.b, 0.4)
        border.width: 2
    }

    // Water fill with shader
    ShaderEffect {
        anchors.fill: parent
        anchors.margins: 2
        clip: true
        
        property real waterLevel: root.displayValue
        property real time: root.time
        property color waterColor: root.color
        property real rippleAge: root.rippleAge
        property real rippleX: root.rippleX

        fragmentShader: `
            #version 440
            layout(location = 0) in vec2 qt_TexCoord0;
            layout(location = 0) out vec4 fragColor;
            
            layout(std140, binding = 0) uniform buf {
                mat4 qt_Matrix;
                float qt_Opacity;
                float waterLevel;
                float time;
                vec3 waterColor;
                float rippleAge;
                float rippleX;
            };
            
            void main() {
                vec2 uv = qt_TexCoord0;
                
                // Natural wave surface
                float wave = sin(uv.x * 12.0 + time * 2.0) * 0.02
                           + sin(uv.x * 20.0 - time * 1.5) * 0.01;
                
                // Ripple effect
                if (rippleAge >= 0.0 && rippleAge < 1.0) {
                    float dist = distance(uv, vec2(rippleX, 1.0 - waterLevel));
                    float ring = exp(-abs(dist - rippleAge * 0.5) * 30.0);
                    wave += ring * exp(-rippleAge * 3.0) * 0.05;
                }
                
                float surfaceY = 1.0 - waterLevel + wave;
                
                // Water gradient
                vec3 deep = waterColor * 0.4;
                vec3 mid = waterColor;
                vec3 surface = waterColor * 1.3;
                
                vec3 water = mix(deep, mid, uv.y);
                water = mix(water, surface, smoothstep(surfaceY - 0.1, surfaceY, uv.y));
                
                // Surface shine line
                float shine = exp(-abs(uv.y - surfaceY) * 100.0);
                water += vec3(0.9, 0.95, 1.0) * shine * 0.6;
                
                // Caustics
                float caustic = sin(uv.x * 30.0 + time * 3.0) * 0.5 + 0.5;
                water += vec3(0.1, 0.15, 0.2) * caustic * 0.2;
                
                float alpha = uv.y > surfaceY ? 0.85 : 0.0;
                fragColor = vec4(water * alpha, alpha) * qt_Opacity;
            }
        `
    }

    // Label
    Text {
        text: root.label
        color: "#ffffff"
        font.pixelSize: 11
        font.bold: true
        anchors.centerIn: parent
        style: Text.Outline
        styleColor: "#1a3a5c"
        visible: root.label !== ""
    }

    // Interaction
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        
        onPressed: function(mouse) {
            let v = 1.0 - (mouse.y / root.height)
            root.userSet(Math.max(0, Math.min(1, v)))
            root.rippleX = mouse.x / root.width
            root.rippleAge = 0.0
        }
        
        onPositionChanged: function(mouse) {
            if (pressed) {
                let v = 1.0 - (mouse.y / root.height)
                root.userSet(Math.max(0, Math.min(1, v)))
            }
        }
        
        onWheel: function(wheel) {
            let delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05
            root.userSet(Math.max(0, Math.min(1, root.value + delta)))
            root.rippleX = 0.5
            root.rippleAge = 0.0
        }
        
        onEntered: parent.opacity = 0.9
        onExited: parent.opacity = 1.0
        Behavior on parent.opacity { NumberAnimation { duration: 150 } }
    }
}

#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float value;
    float rippleTime;
    float rippleX;
    float cavaBass;
} ubuf;

void main() {
    vec2 uv = qt_TexCoord0;
    
    // Tube shape (rounded corners)
    vec2 center = vec2(0.5, 0.5);
    vec2 d = abs(uv - center) - vec2(0.4, 0.5);
    float dist = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
    if (dist > 0.05) {
        fragColor = vec4(0.0);
        return;
    }

    float waterLevel = ubuf.value;
    
    // Surface waves (vertical tube, so waves are horizontal across Y)
    float wave = sin(uv.y * 30.0 + ubuf.time * 2.0) * 0.01 + 
                 sin(uv.y * 50.0 - ubuf.time * 3.0) * 0.005;
                 
    // Cava reaction
    wave += ubuf.cavaBass * 0.02 * sin(uv.y * 10.0 + ubuf.time * 5.0);
    
    float surfaceY = 1.0 - waterLevel + wave;
    
    // Ripple
    float ripple = 0.0;
    float rippleAge = ubuf.time - ubuf.rippleTime;
    if (rippleAge < 1.5 && rippleAge > 0.0) {
        float rippleDist = distance(uv, vec2(ubuf.rippleX, 1.0 - waterLevel));
        float rippleRadius = rippleAge * 0.3;
        float rippleWidth = 0.05;
        if (abs(rippleDist - rippleRadius) < rippleWidth) {
            ripple = (1.0 - rippleAge / 1.5) * 0.1;
        }
    }
    surfaceY -= ripple;

    if (uv.y > surfaceY) {
        // Water body
        vec3 deep = vec3(0.05, 0.15, 0.4);
        vec3 mid = vec3(0.2, 0.5, 0.85);
        vec3 surface = vec3(0.6, 0.85, 1.0);
        
        vec3 waterColor = mix(mid, deep, smoothstep(0.2, 1.0, uv.y));
        waterColor = mix(waterColor, surface, smoothstep(0.0, 0.05, surfaceY - uv.y));
        
        // Shine line
        float shine = smoothstep(0.02, 0.0, abs(uv.y - surfaceY)) * 0.6;
        
        vec3 finalColor = waterColor + vec3(shine);
        float alpha = 1.0;
        fragColor = vec4(finalColor * alpha, alpha) * ubuf.qt_Opacity;
    } else {
        // Air (glass tint)
        fragColor = vec4(0.6, 0.85, 1.0, 0.1) * ubuf.qt_Opacity;
    }
}

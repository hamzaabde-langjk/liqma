#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float mouseX;
    float mouseY;
};

void main() {
    vec2 uv = qt_TexCoord0;
    
    // Create organic water surface with multiple wave layers
    float wave1 = sin(uv.x * 8.0 + time * 0.5) * 0.02;
    float wave2 = sin(uv.x * 15.0 - time * 0.8) * 0.01;
    float wave3 = sin(uv.x * 25.0 + time * 1.2) * 0.005;
    
    float surface = wave1 + wave2 + wave3;
    
    // Mouse interaction ripple
    float mouseDist = distance(uv, vec2(mouseX, mouseY));
    float ripple = exp(-mouseDist * 8.0) * sin(mouseDist * 20.0 - time * 3.0) * 0.03;
    surface += ripple;
    
    // Water depth gradient
    vec3 deepColor = vec3(0.05, 0.15, 0.35);
    vec3 midColor = vec3(0.15, 0.40, 0.75);
    vec3 surfaceColor = vec3(0.40, 0.70, 0.95);
    
    // Mix colors based on depth and surface
    float depth = uv.y + surface;
    vec3 waterColor = mix(deepColor, midColor, smoothstep(0.3, 0.7, depth));
    waterColor = mix(waterColor, surfaceColor, smoothstep(0.7, 0.95, depth));
    
    // Add caustic-like light patterns
    float caustic1 = sin(uv.x * 10.0 + time) * cos(uv.y * 10.0 - time * 0.7);
    float caustic2 = sin(uv.x * 20.0 - time * 0.5) * cos(uv.y * 15.0 + time * 0.3);
    float caustics = (caustic1 + caustic2) * 0.5 + 0.5;
    waterColor += vec3(0.1, 0.2, 0.3) * caustics * 0.3;
    
    // Surface shine
    float shine = exp(-abs(uv.y - 0.5 - surface) * 50.0);
    waterColor += vec3(0.6, 0.8, 1.0) * shine * 0.4;
    
    // Rounded corners for panel
    vec2 center = uv - 0.5;
    float cornerRadius = 0.45;
    float distFromCenter = length(center * vec2(1.0, 1.2));
    float panelMask = 1.0 - smoothstep(cornerRadius - 0.02, cornerRadius + 0.02, distFromCenter);
    
    float alpha = panelMask * 0.85;
    fragColor = vec4(waterColor * alpha, alpha) * qt_Opacity;
}

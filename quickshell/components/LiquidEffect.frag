#version 440

layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;

layout(binding=1) uniform sampler2D source;

layout(std140, binding=0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    vec2 mousePos;
    vec2 resolution;
    float blobRadius;
    float threshold;
};

float smin(float a, float b, float k) {
    float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

float sdCircle(vec2 p, vec2 center, float radius) {
    return length(p - center) - radius;
}

float noise(vec2 p) {
    return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float smoothNoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    
    float a = noise(i);
    float b = noise(i + vec2(1.0, 0.0));
    float c = noise(i + vec2(0.0, 1.0));
    float d = noise(i + vec2(1.0, 1.0));
    
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 pixelPos = uv * resolution;
    
    vec2 mouse = mousePos;
    vec2 center = resolution * 0.5;
    
    float distToMouse = length(pixelPos - mouse);
    
    float wave = sin(distToMouse * 0.05 - time * 3.0) * 0.5 + 0.5;
    wave *= exp(-distToMouse * 0.01);
    
    float field = 0.0;
    
    float r1 = blobRadius * (1.0 + wave * 0.3);
    field += r1 * r1 / (dot(pixelPos - mouse, pixelPos - mouse) + 0.001);
    
    vec2 offset1 = vec2(sin(time * 1.5) * 50.0, cos(time * 1.3) * 50.0);
    vec2 pos1 = mouse + offset1;
    float r2 = blobRadius * 0.6;
    field += r2 * r2 / (dot(pixelPos - pos1, pixelPos - pos1) + 0.001);
    
    vec2 offset2 = vec2(cos(time * 1.7) * 70.0, sin(time * 1.1) * 70.0);
    vec2 pos2 = mouse + offset2;
    float r3 = blobRadius * 0.4;
    field += r3 * r3 / (dot(pixelPos - pos2, pixelPos - pos2) + 0.001);
    
    float alpha = smoothstep(threshold - 0.1, threshold + 0.1, field);
    
    vec4 waterColor1 = vec4(0.3, 0.7, 0.9, 0.8);
    vec4 waterColor2 = vec4(0.1, 0.4, 0.7, 0.9);
    
    float colorMix = clamp(field / (threshold * 2.0), 0.0, 1.0);
    vec4 waterColor = mix(waterColor2, waterColor1, colorMix);
    
    float highlight = pow(wave, 3.0) * 0.5;
    waterColor.rgb += highlight;
    
    vec4 bgColor = texture(source, uv);
    
    vec3 finalColor = mix(bgColor.rgb, waterColor.rgb, alpha * qt_Opacity);
    float finalAlpha = max(bgColor.a, alpha * qt_Opacity);
    
    fragColor = vec4(finalColor, finalAlpha);
}

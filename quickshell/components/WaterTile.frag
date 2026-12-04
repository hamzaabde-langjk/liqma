#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float fill;    // 0..1 how far the water has filled the pill (left -> right)
    float press;   // 0..1 splash while pressed
    float dim;     // 0..1 greys out
    vec2 resolution;
};

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float sdRoundRect(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    vec2 p = qt_TexCoord0 * resolution;
    vec2 c = p - resolution * 0.5;
    vec2 b = resolution * 0.5 - 1.0;
    float d = sdRoundRect(c, b, b.y);
    float shape = 1.0 - smoothstep(-1.0, 1.0, d);
    if (shape < 0.002) {
        fragColor = vec4(0.0);
        return;
    }

    // water front moving left -> right with a wavy edge
    float amp = 1.2 + press * 3.0;
    float front = fill * (resolution.x + 24.0) - 12.0
                + sin(p.y * 0.35 + time * 3.0) * amp
                + sin(p.y * 0.17 - time * 2.0) * amp * 0.6;
    float waterMask = (1.0 - smoothstep(front - 1.0, front + 1.0, p.x)) * smoothstep(0.0, 0.03, fill);

    float dw = clamp(p.x / resolution.x, 0.0, 1.0);
    vec3 cTop  = vec3(0.60, 0.85, 1.00);
    vec3 cMid  = vec3(0.20, 0.50, 0.85);
    vec3 cDeep = vec3(0.05, 0.15, 0.40);
    vec3 water = mix(cTop, cMid, smoothstep(0.0, 0.6, 1.0 - dw));
    water = mix(water, cDeep, smoothstep(0.7, 1.0, 1.0 - dw) * 0.6);
    water += vec3(noise(vec2(p.x * 0.08 + time * 0.4, p.y * 0.12)) * 0.18);
    water += vec3(smoothstep(3.0, 0.0, abs(p.x - front)) * 0.7 * waterMask);

    vec3 col = vec3(0.75, 0.90, 1.00);
    float a = 0.14;
    col = mix(col, water, waterMask);
    a = mix(a, 0.92, waterMask);

    float rim = exp(d * 0.6);
    col += vec3(0.9, 0.97, 1.0) * rim * 0.45;
    a = max(a, rim * 0.5);

    float gray = dot(col, vec3(0.299, 0.587, 0.114));
    col = mix(col, vec3(gray), dim * 0.85) * (1.0 - 0.35 * dim);
    col = clamp(col, 0.0, 1.0);

    a *= shape;
    fragColor = vec4(col * a, a) * qt_Opacity;   // premultiplied alpha
}

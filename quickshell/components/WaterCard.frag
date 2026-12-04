#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float hover;    // 0..1 pointer is over the card
    float radius;   // corner radius in px (from the Omarchy theme)
    vec2 resolution;
    vec2 mouse;     // pointer position in px
};

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void main() {
    vec2 px = qt_TexCoord0 * resolution;

    // rounded card shape
    vec2 c = px - resolution * 0.5;
    vec2 b = resolution * 0.5;
    float r = min(radius, min(b.x, b.y));
    vec2 q = abs(c) - b + r;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
    float mask = 1.0 - smoothstep(-1.0, 1.0, d);
    if (mask < 0.002) {
        fragColor = vec4(0.0);
        return;
    }

    // deep water gradient (dark enough for the light panel text to stay readable)
    float depth = clamp(px.y / resolution.y, 0.0, 1.0);
    vec3 cTop  = vec3(0.14, 0.38, 0.66);
    vec3 cMid  = vec3(0.07, 0.22, 0.46);
    vec3 cDeep = vec3(0.03, 0.09, 0.24);
    vec3 col = mix(cTop, cMid, smoothstep(0.0, 0.5, depth));
    col = mix(col, cDeep, smoothstep(0.4, 1.0, depth));

    // slow caustics and drifting light bands
    float n1 = noise(px * 0.018 + vec2(time * 0.08, time * 0.05));
    float n2 = noise(px * 0.045 - vec2(time * 0.10, time * 0.04));
    col += vec3(n1 * n2) * 0.16;
    float band = sin(px.x * 0.012 + px.y * 0.020 + time * 0.6) * 0.5 + 0.5;
    col += vec3(0.04, 0.08, 0.10) * band * (1.0 - depth);

    // moving water surface highlight along the top edge
    float surf = 3.0 + sin(px.x * 0.050 + time * 1.6) * 1.3 + sin(px.x * 0.021 - time * 1.1) * 1.6;
    col += vec3(0.80, 0.95, 1.00) * smoothstep(4.0, 0.0, abs(px.y - surf)) * 0.55;

    // ripple around the pointer
    if (hover > 0.01) {
        float md = distance(px, mouse);
        float rip = sin(md * 0.12 - time * 6.0) * exp(-md * 0.018) * hover;
        col += vec3(0.25, 0.55, 0.75) * rip * 0.12;
    }

    // soft light just inside the edge
    col += vec3(0.50, 0.80, 1.00) * exp(d * 0.5) * 0.15;
    col = clamp(col, 0.0, 1.0);

    float alpha = 0.90 * mask;
    fragColor = vec4(col * alpha, alpha) * qt_Opacity;   // premultiplied alpha
}

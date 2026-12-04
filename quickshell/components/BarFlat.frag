#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float barH;
    float style;     // 1 = glass, 2 = solid, 3 = neon
    float hue;       // radians, rotates the accent colour
    float audioOn;   // 0 = cava effect disabled
    float flipV;     // 1 = bar at the bottom of the screen
    vec2 resolution;
    vec2 mousePos;   // pointer in bar space (x, distance from the screen edge), -1000 = none
};

layout(binding = 1) uniform sampler2D audio;

float audioAt(float x) {
    float u = abs(x / resolution.x * 2.0 - 1.0);
    return textureLod(audio, vec2(u, 0.5), 0.0).r * audioOn;
}
float smoothAudio(float x) {
    return audioAt(x - 60.0) * 0.15 + audioAt(x - 30.0) * 0.2 + audioAt(x) * 0.3
         + audioAt(x + 30.0) * 0.2 + audioAt(x + 60.0) * 0.15;
}

vec3 hueRotate(vec3 c, float a) {
    const vec3 k = vec3(0.57735027);
    float ca = cos(a);
    return c * ca + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - ca);
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void main() {
    vec2 p = qt_TexCoord0 * resolution;
    if (flipV > 0.5) p.y = resolution.y - p.y;          // p.y = distance from the screen edge

    if (p.y > barH + 1.0) {
        fragColor = vec4(0.0);
        return;
    }
    float inside = 1.0 - smoothstep(barH - 0.5, barH + 0.5, p.y);
    float edge = barH - p.y;                            // distance to the inner edge of the bar

    vec3 accent  = hueRotate(vec3(0.20, 0.65, 1.00), hue);
    vec3 accent2 = hueRotate(vec3(0.20, 0.65, 1.00), hue + 1.2);
    float lvl = smoothAudio(p.x);

    vec3 col;
    float a;

    if (style < 1.5) {
        // ---------- glass ----------
        col = mix(accent * 0.55 + 0.30, accent * 0.25 + 0.10, clamp(p.y / barH, 0.0, 1.0));
        col += vec3(noise(vec2(p.x * 0.01 + time * 0.1, p.y * 0.05)) * 0.08);
        col += vec3(0.05) * (sin(p.x * 0.012 + time * 0.5) * 0.5 + 0.5);
        col += vec3(1.0) * smoothstep(1.6, 0.0, p.y) * 0.45;                 // light on the outer edge
        col += vec3(1.0) * smoothstep(2.2, 0.0, edge) * 0.55;                // inner edge
        col += accent * 1.2 * exp(-edge * 0.12) * lvl * 0.9;                 // cava glow along the inner edge
        a = 0.42 + 0.25 * smoothstep(3.0, 0.0, edge);
    } else if (style < 2.5) {
        // ---------- solid ----------
        col = mix(vec3(0.085, 0.095, 0.125), vec3(0.055, 0.060, 0.085), clamp(p.y / barH, 0.0, 1.0));
        float line = smoothstep(2.6, 1.0, edge);
        col = mix(col, accent * (0.65 + lvl * 0.9), line);
        col += accent * exp(-edge * 0.25) * lvl * 0.35;
        a = 0.97;
    } else {
        // ---------- neon ----------
        col = vec3(0.02, 0.03, 0.06) + accent * 0.04;
        a = 0.80;
        float core = smoothstep(2.0, 0.4, edge);
        col += accent * exp(-edge * 0.22) * (0.55 + lvl * 0.8);
        col = mix(col, vec3(0.9, 1.0, 1.0), core * 0.9);

        // equalizer: bars rising from the neon line (only with cava on)
        if (audioOn > 0.5) {
            float cell = 10.0;
            float cx = (floor(p.x / cell) + 0.5) * cell;
            float l = audioAt(cx);
            float h = l * barH * 0.85;
            float inBar = (1.0 - smoothstep(2.5, 3.5, abs(p.x - cx))) * (1.0 - smoothstep(h - 1.0, h + 1.0, edge)) * step(3.0, edge);
            vec3 bc = mix(accent, accent2, clamp(p.x / resolution.x, 0.0, 1.0));
            col = mix(col, bc, inBar * 0.9);
            col += bc * exp(-max(edge - h, 0.0) * 0.3) * smoothstep(0.05, 0.3, l) * 0.25;
        }
    }

    // soft light under the pointer
    if (mousePos.x > -500.0)
        col += accent * exp(-distance(p, mousePos) * 0.03) * 0.25;

    col = clamp(col, 0.0, 1.0);
    float alpha = a * inside;
    fragColor = vec4(col * alpha, alpha) * qt_Opacity;   // premultiplied alpha
}

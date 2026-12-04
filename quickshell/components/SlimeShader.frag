#version 440


layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float barH;
    float isDragging;
    float hueShift;   // radians, changes randomly while music plays
    float hueAmount;  // 0 = original colours, 1 = fully shifted
    float flipV;      // 1 = bar at the bottom of the screen (everything mirrored)
    float audioOn;    // 0 = cava effect disabled
    vec2 resolution;
    vec2 mousePos;
    vec2 mouseVelocity;
    vec4 blob;    // x, y, radius  : the grabbed lump of water
    vec4 neckA;   // x, y, radius  : strand between bar and lump
    vec4 neckB;
    vec4 splash;  // x, birthTime, amplitude : ripple after release
};

layout(binding = 1) uniform sampler2D audio;

// cava level (0..1) at column x, mirrored so the bass sits in the middle
float audioAt(float x) {
    float u = abs(x / resolution.x * 2.0 - 1.0);
    return textureLod(audio, vec2(u, 0.5), 0.0).r * audioOn;
}

// rotate the hue of a colour around the grey axis
vec3 hueRotate(vec3 c, float a) {
    const vec3 k = vec3(0.57735027);
    float ca = cos(a);
    return c * ca + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - ca);
}

// audio smoothed over ~200 px -> big round lobes instead of jagged teeth
float smoothAudio(float x) {
    return audioAt(x - 80.0) * 0.12 + audioAt(x - 40.0) * 0.22 + audioAt(x) * 0.32
         + audioAt(x + 40.0) * 0.22 + audioAt(x + 80.0) * 0.12;
}

// Neon wave line flowing through the water; its height follows the music.
float waveY(float x, float phase, float ampScale) {
    float l = smoothAudio(x);
    float carrier = sin(x * 0.045 - time * 5.0 + phase) * 0.65
                  + sin(x * 0.110 + time * 3.3 + phase * 2.0) * 0.35;
    return barH * 0.52 + carrier * (3.0 + l * 30.0) * ampScale;
}

// distance in px to the line, corrected for slope so thickness stays constant
float lineDist(vec2 p, float phase, float ampScale) {
    float y  = waveY(p.x, phase, ampScale);
    float sl = (waveY(p.x + 2.0, phase, ampScale) - waveY(p.x - 2.0, phase, ampScale)) * 0.25;
    return abs(p.y - y) / sqrt(1.0 + sl * sl);
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// smooth union: makes two shapes melt into each other like a liquid
float smin(float a, float b, float k) {
    float h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

// height (in pixels from the top) of the water surface at column x
float surfaceH(float x) {
    float w = sin(x * 0.004 + time * 0.8) * 0.40
            + sin(x * 0.008 - time * 1.2) * 0.35
            + sin(x * 0.015 + time * 1.7) * 0.25
            + sin(x * 0.027 - time * 2.3) * 0.15
            + sin(x * 0.050 + time * 3.1) * 0.08;
    float s = 5.0 + w * 3.5;

    // hover ripple travelling outward from the cursor
    if (mousePos.x > -500.0) {
        float dx = abs(x - mousePos.x);
        float boost = 1.0 + clamp(length(mouseVelocity) * 0.05, 0.0, 2.0);
        s += sin(dx * 0.15 - time * 8.0) * exp(-dx * 0.02) * 5.0 * boost;
    }

    // splash ripple after releasing the water
    float age = time - splash.y;
    if (splash.z > 0.0 && age > 0.0 && age < 5.0) {
        float sdx = abs(x - splash.x);
        float front = age * 700.0;
        float reached = smoothstep(front, front - 80.0, sdx);
        s += splash.z * exp(-age * 1.3) * sin(sdx * 0.045 - age * 9.0)
             * exp(-sdx * 0.003) * reached;
    }
    return s;
}

// signed distance to the liquid (negative = inside)
float field(vec2 p) {
    float top = surfaceH(p.x);
    float lvl = audioAt(p.x);
    float bottom = barH - 3.0 + sin(p.x * 0.02 + time * 1.5) * 1.5 + lvl * 5.0;
    float d = max(top - p.y, p.y - bottom);

    float k = 26.0;
    if (blob.z  > 0.5) d = smin(d, length(p - blob.xy)  - blob.z,  k);
    if (neckA.z > 0.5) d = smin(d, length(p - neckA.xy) - neckA.z, k);
    if (neckB.z > 0.5) d = smin(d, length(p - neckB.xy) - neckB.z, k);
    return d;
}

void main() {
    vec2 p = qt_TexCoord0 * resolution;
    if (flipV > 0.5) p.y = resolution.y - p.y;
    float aspect = resolution.x / resolution.y;

    float d = field(p);
    float mask = 1.0 - smoothstep(-1.0, 1.0, d);
    if (mask <= 0.002) {
        fragColor = vec4(0.0);
        return;
    }

    // surface normal from the distance field (points outward)
    vec2 e = vec2(1.5, 0.0);
    vec2 g = vec2(field(p + e.xy) - field(p - e.xy),
                  field(p + e.yx) - field(p - e.yx));
    vec2 n = g / max(length(g), 1e-4);

    // colour gradient: by height in the bar and by thickness of the liquid
    float depth = clamp((p.y - 5.0) / barH, 0.0, 1.0);
    float thick = 1.0 - exp(d * 0.08);
    float gd = clamp(depth * 0.65 + thick * 0.35, 0.0, 1.0);

    vec3 cTop  = vec3(0.60, 0.85, 1.00);
    vec3 cMid  = vec3(0.20, 0.50, 0.85);
    vec3 cDeep = vec3(0.05, 0.15, 0.40);
    vec3 col = mix(cTop, cMid, smoothstep(0.0, 0.45, gd));
    col = mix(col, cDeep, smoothstep(0.35, 1.0, gd));

    // caustics / bubbles
    float nz = noise(vec2(p.x / resolution.y * 4.0, p.y / resolution.y * 4.0) + vec2(time * 0.15, time * 0.3));
    col += vec3(nz * 0.2);

    // rim light + specular highlight along the liquid edge
    float rim = exp(d * 0.4);
    float lit = max(dot(n, normalize(vec2(-0.35, -1.0))), 0.0);
    col += vec3(0.9, 0.97, 1.0) * rim * lit * 0.9;
    col += vec3(1.0) * pow(lit, 10.0) * rim * 0.8;
    col += vec3(0.3, 0.6, 0.9) * rim * 0.2;

    // cursor glow
    if (mousePos.x > -500.0)
        col += vec3(0.5, 0.9, 1.0) * exp(-distance(p, mousePos) * 0.02) * 0.6;

    col += vec3(0.04, 0.07, 0.10) * isDragging;
    col = mix(col, vec3(0.55, 0.92, 1.0), audioAt(p.x) * 0.25);
    // neon wave lines (inside the bar only)
    if (audioOn > 0.5 && p.y < barH) {
        float energy = clamp(smoothAudio(p.x) * 1.6, 0.0, 1.0);
        float inten = (0.30 + 0.70 * energy)
                    * smoothstep(0.0, 70.0, p.x) * smoothstep(0.0, 70.0, resolution.x - p.x);

        float d1 = lineDist(p, 0.0, 1.0);
        col += vec3(0.25, 0.90, 1.00) * exp(-d1 * 0.22) * 0.55 * inten;
        col = mix(col, vec3(0.90, 1.00, 1.00), smoothstep(1.6, 0.4, d1) * inten);

        float d2 = lineDist(p, 2.1, 0.7);
        col += vec3(0.70, 0.50, 1.00) * exp(-d2 * 0.25) * 0.40 * inten;
        col = mix(col, vec3(0.85, 0.80, 1.00), smoothstep(1.2, 0.3, d2) * inten * 0.8);
    }
    col = mix(col, hueRotate(col, hueShift), hueAmount);
    col = clamp(col, 0.0, 1.0);

    float alpha = mask * (0.90 + depth * 0.08);
    fragColor = vec4(col * alpha, alpha) * qt_Opacity;   // premultiplied
}

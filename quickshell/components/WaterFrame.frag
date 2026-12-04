#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float appear;   // 0..1, water rises around the panel
    vec4 rect;      // x, y, w, h of the Omarchy panel inside this window (px)
    vec2 resolution;
};

layout(binding = 1) uniform sampler2D audio;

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
    vec2 c = rect.xy + rect.zw * 0.5;
    vec2 p = px - c;
    vec2 b = rect.zw * 0.5;

    // signed distance to the panel (0 = its edge, > 0 = outside)
    float R = 12.0;
    vec2 q = abs(p) - b + R;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - R;

    // wobble travelling around the border, pushed by the music
    float a = atan(p.y, p.x);
    float lvl = textureLod(audio, vec2(abs(a) / 3.14159265, 0.5), 0.0).r;
    float wob = sin(a * 9.0 + time * 1.7) * 1.4
              + sin(a * 17.0 - time * 2.3) * 0.9
              + sin(px.x * 0.05 + px.y * 0.04 + time * 1.2) * 0.8;
    float dd = d + wob * (0.6 + lvl * 2.5) * appear * 0.8;

    float inner = -7.0;                 // water reaches a little inside the panel's own border
    float outer = 11.0 * appear;        // and rises outside it
    float ring = smoothstep(inner - 1.0, inner + 1.0, d) * (1.0 - smoothstep(outer - 1.0, outer + 1.0, dd));

    // soft blue glow outside the water
    float glow = exp(-max(dd - outer, 0.0) * 0.16) * 0.22 * appear * smoothstep(-2.0, 0.0, d) * (1.0 - ring);

    // water colour: darker inside, lighter meniscus outside
    float t = smoothstep(inner, outer, dd);
    vec3 cMid = vec3(0.20, 0.50, 0.85);
    vec3 cTop = vec3(0.60, 0.85, 1.00);
    vec3 col = mix(cMid, cTop, t);
    col += vec3(noise(px * 0.08 + vec2(time * 0.3, time * 0.2))) * 0.18;

    // light from the top-left
    float lit = clamp(dot(normalize(p / max(b, vec2(1.0)) + 0.001), normalize(vec2(-0.6, -0.8))), 0.0, 1.0);
    col += vec3(0.9, 0.97, 1.0) * lit * smoothstep(0.4, 1.0, t) * 0.6;
    col += vec3(0.5, 0.9, 1.0) * lvl * 0.35;
    col = clamp(col, 0.0, 1.0);

    float aR = ring * 0.92;
    float aG = glow;
    float alpha = aR + aG * (1.0 - aR);
    vec3 rgb = col * aR + vec3(0.35, 0.80, 1.0) * aG * (1.0 - aR);
    fragColor = vec4(rgb, alpha) * qt_Opacity;   // premultiplied alpha
}

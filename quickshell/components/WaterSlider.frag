#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float level;      // 0..1 water level
    float agitation;  // 0..1 extra surface motion while dragging
    float slosh;      // damped spring: tilt of the surface
    float dim;        // 0..1 greys the water out (muted / unavailable)
    float hueShift;   // radians, gives each tube its own colour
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

vec3 hueRotate(vec3 c, float a) {
    const vec3 k = vec3(0.57735027);
    float ca = cos(a);
    return c * ca + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - ca);
}

void main() {
    vec2 p = qt_TexCoord0 * resolution;

    // glass tube = vertical capsule
    float cx = resolution.x * 0.5;
    float hw = resolution.x * 0.5 - 5.0;
    float y0 = 5.0;
    float y1 = resolution.y - 5.0;
    vec2 q = vec2(p.x - cx, p.y - clamp(p.y, y0 + hw, y1 - hw));
    float d = length(q) - hw;
    float tube = 1.0 - smoothstep(-1.0, 1.0, d);
    if (tube < 0.002) {
        fragColor = vec4(0.0);
        return;
    }

    // water surface
    float x = p.x - cx;
    float amp = 1.0 + agitation * 3.5;
    float surf = y1 - level * (y1 - y0);
    surf += (sin(p.x * 0.16 + time * 2.2) * 1.4 + sin(p.x * 0.09 - time * 1.5) * 1.0) * amp;
    surf += slosh * x * 0.6 + slosh * sin(p.x * 0.20 + time * 6.0) * 2.0;

    float waterMask = smoothstep(surf - 1.0, surf + 1.0, p.y) * smoothstep(0.0, 0.03, level);
    float dw = clamp((p.y - surf) / (y1 - y0), 0.0, 1.0);

    vec3 cTop  = vec3(0.60, 0.85, 1.00);
    vec3 cMid  = vec3(0.20, 0.50, 0.85);
    vec3 cDeep = vec3(0.05, 0.15, 0.40);
    vec3 water = mix(cTop, cMid, smoothstep(0.0, 0.45, dw));
    water = mix(water, cDeep, smoothstep(0.35, 1.0, dw));

    // caustics
    float n = noise(vec2(p.x * 0.10, p.y * 0.06 + time * 0.5)) * noise(vec2(p.x * 0.05 - time * 0.2, p.y * 0.04));
    water += vec3(n * 0.5);

    // surface shine
    float shine = smoothstep(3.0, 0.0, abs(p.y - surf)) * waterMask;
    water += vec3(shine * 0.8);

    // empty glass
    vec3 col = vec3(0.75, 0.90, 1.00);
    float a = 0.14;
    col = mix(col, water, waterMask);
    a = mix(a, 0.92, waterMask);

    // glass rim + vertical specular streak on the left
    float rim = exp(d * 0.6);
    float sx = p.x - (cx - hw * 0.55);
    float streak = exp(-sx * sx / (2.0 * 2.2 * 2.2))
                 * smoothstep(y0 + hw * 0.5, y0 + hw, p.y)
                 * smoothstep(y1 - hw * 0.5, y1 - hw, p.y);
    col += vec3(0.90, 0.97, 1.00) * (rim * 0.5 + streak * 0.4);
    a = max(a, max(rim * 0.55, streak * 0.35));

    col = hueRotate(col, hueShift);
    float gray = dot(col, vec3(0.299, 0.587, 0.114));
    col = mix(col, vec3(gray), dim * 0.85) * (1.0 - 0.35 * dim);
    col = clamp(col, 0.0, 1.0);

    a *= tube;
    fragColor = vec4(col * a, a) * qt_Opacity;   // premultiplied alpha
}

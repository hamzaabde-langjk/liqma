#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float mouseY;     // pointer height inside the panel (px)
    float hover;      // 0..1, fades in while the pointer is on the panel
    float flip;       // 0 = surface on the left (right sidebar), 1 = surface on the right (left dock)
    float edgeBase;   // resting distance of the surface from the panel edge (px)
    float audioAmp;   // how far the music pushes the surface (px)
    float barMax;     // longest neon bar inside the water (px), 0 = no bars
    float topFade;    // soft fade-in at the top so it melts into the top bar (px)
    float capR;       // radius of the rounded top corner of the water (px)
    float fishCount;  // how many fish swim in the water (0 = none)
    vec2 resolution;
    // fish i: fa = (x, y, tilt, length px)   fb = (tail phase, species, depth 0 far..1 near, facing -1..1)
    vec4 fa0;
    vec4 fa1;
    vec4 fa2;
    vec4 fa3;
    vec4 fa4;
    vec4 fa5;
    vec4 fa6;
    vec4 fa7;
    vec4 fb0;
    vec4 fb1;
    vec4 fb2;
    vec4 fb3;
    vec4 fb4;
    vec4 fb5;
    vec4 fb6;
    vec4 fb7;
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

// ---------------------------------------------------------------------------------------
// Fish
// ---------------------------------------------------------------------------------------
void fishPalette(float sp, out vec3 back, out vec3 belly, out vec3 fin) {
    if (sp < 0.5)      { back = vec3(0.95, 0.42, 0.08); belly = vec3(1.00, 0.82, 0.55); fin = vec3(1.00, 0.55, 0.15); }   // goldfish
    else if (sp < 1.5) { back = vec3(0.08, 0.30, 0.85); belly = vec3(0.35, 0.62, 1.00); fin = vec3(1.00, 0.85, 0.15); }   // blue tang
    else if (sp < 2.5) { back = vec3(0.28, 0.52, 0.66); belly = vec3(0.90, 0.96, 1.00); fin = vec3(0.95, 0.35, 0.30); }   // neon / silver
    else if (sp < 3.5) { back = vec3(1.00, 0.80, 0.15); belly = vec3(1.00, 0.95, 0.60); fin = vec3(1.00, 0.70, 0.10); }   // butterflyfish
    else               { back = vec3(0.97, 0.97, 0.95); belly = vec3(1.00, 1.00, 1.00); fin = vec3(0.95, 0.50, 0.20); }   // koi
}

// One fish. A = (x, y, tilt, length), B = (tail phase, species, depth, facing). Returns rgb + coverage.
vec4 drawFish(vec2 p, vec4 A, vec4 B) {
    vec2 d0 = p - A.xy;
    float sz = A.w;
    if (dot(d0, d0) > sz * sz * 0.64) return vec4(0.0);

    // into the fish's own space: head at +x, length 1, back at -y
    float c = cos(A.z);
    float sn = sin(A.z);
    vec2 q = vec2(c * d0.x + sn * d0.y, -sn * d0.x + c * d0.y) / sz;
    float fx = B.w;
    if (abs(fx) < 0.1) fx = fx < 0.0 ? -0.1 : 0.1;      // turning around: the fish gets thin and flips
    q.x /= fx;
    float aa = 1.2 / sz;

    float u = q.x;
    float ph = B.x;

    // swimming: the wave grows from the head to the tail
    float amp = 0.085 * (0.12 + 0.88 * smoothstep(0.45, -0.5, u));
    float y = q.y - sin(u * 8.0 - ph) * amp;

    // body profile (widest at the front third, thin at the tail stalk)
    float s0 = clamp((u + 0.30) / 0.80, 0.0, 1.0);
    float h;
    if (s0 >= 0.42) {
        float k = (s0 - 0.42) / 0.58;
        h = 0.20 * sqrt(max(1.0 - k * k, 0.0));
    } else {
        h = 0.035 + 0.165 * pow(s0 / 0.42, 1.2);
    }
    float dBody = abs(y) - h;
    float bodyA = (1.0 - smoothstep(-aa, aa, dBody)) * step(-0.30, u) * step(u, 0.50);

    vec3 back, belly, fin;
    fishPalette(B.y, back, belly, fin);

    // tail fin (forked)
    float ut = -0.28 - u;
    float tailHalf = 0.035 + ut * 0.78;
    float notch = max(0.0, (ut - 0.08) * 0.85);
    float tailA = (1.0 - smoothstep(-aa, aa, abs(y) - tailHalf)) * smoothstep(-aa, aa, abs(y) - notch)
                * step(0.0, ut + aa) * step(ut, 0.23);

    // dorsal fin (on the back = -y) and anal fin (belly)
    float du = (u + 0.14) / 0.32;
    float dfH = 0.15 * pow(sin(3.14159 * clamp(du, 0.0, 1.0)), 0.8) * (1.0 - 0.5 * du);
    float dorsalA = step(0.0, du) * step(du, 1.0)
                  * (1.0 - smoothstep(-aa, aa, (-y) - (h + dfH))) * smoothstep(-aa, aa, (-y) - (h - 0.03));
    float au = (u + 0.14) / 0.2;
    float afH = 0.07 * pow(sin(3.14159 * clamp(au, 0.0, 1.0)), 0.8);
    float analA = step(0.0, au) * step(au, 1.0)
                * (1.0 - smoothstep(-aa, aa, y - (h + afH))) * smoothstep(-aa, aa, y - (h - 0.03));

    // pectoral fin: small flapping oval behind the gill
    float fa = 0.55 + 0.45 * sin(ph * 0.5);
    vec2 pf = vec2(u - 0.17, y - 0.06);
    pf = vec2(cos(fa) * pf.x + sin(fa) * pf.y, -sin(fa) * pf.x + cos(fa) * pf.y);
    float pectA = 1.0 - smoothstep(-0.12, 0.12, length(pf / vec2(0.075, 0.024)) - 1.0);

    // fins are thin and show their rays
    float rays = 0.78 + 0.22 * sin(u * 120.0 + y * 40.0);
    vec3 finCol = fin * rays;
    float finA = max(max(tailA, dorsalA), analA) * 0.80;

    // body colour: dark back, light belly, scales, lateral line, gill, soft sheen
    float ty = clamp(0.5 + y / (2.0 * max(h, 0.02)), 0.0, 1.0);
    vec3 bc = mix(back, belly, smoothstep(0.30, 0.90, ty));
    if (B.y > 3.5) {                                              // koi patches
        float pt = smoothstep(0.55, 0.62, noise(vec2(u * 5.0 + B.z * 7.0, y * 9.0 + 3.1)));
        bc = mix(bc, vec3(0.95, 0.45, 0.12), pt * (1.0 - smoothstep(0.55, 0.95, ty)));
    } else if (B.y > 2.5) {                                       // butterflyfish: dark band through the eye
        bc = mix(bc, vec3(0.05, 0.05, 0.08), smoothstep(0.035, 0.015, abs(u - 0.33)));
    } else if (B.y > 1.5) {                                       // neon: bright stripe along the side
        bc = mix(bc, vec3(0.95, 0.25, 0.30), smoothstep(0.035, 0.015, abs(y + 0.01)) * step(u, 0.30));
    } else if (B.y > 0.5) {                                       // tang: dark tail stalk
        bc = mix(bc, vec3(0.02, 0.05, 0.25), smoothstep(-0.05, -0.20, u));
    }
    bc *= 0.93 + 0.07 * sin(u * 110.0) * sin(y * 110.0);
    bc *= 1.0 - 0.10 * smoothstep(0.01, 0.0, abs(y));              // lateral line
    bc += vec3(0.30) * smoothstep(0.20, 0.0, abs(ty - 0.22)) * 0.45;
    bc *= 1.0 - 0.30 * smoothstep(-0.035, 0.0, dBody);             // darker outline
    float gill = smoothstep(0.010, 0.0, abs(u - (0.26 - 0.9 * y * y))) * step(abs(y), h);
    bc *= 1.0 - 0.35 * gill;

    // eye
    vec2 ev = vec2(u - 0.375, y + 0.035);
    float de = length(ev);
    float eyeW = 1.0 - smoothstep(0.026, 0.030, de);
    float eyeP = 1.0 - smoothstep(0.013, 0.017, de);
    float eyeH = 1.0 - smoothstep(0.004, 0.007, length(ev - vec2(-0.006, -0.006)));

    // layers: fins behind, then body, pectoral fin, eye
    vec3 res = finCol;
    float ra = finA;
    res = mix(res, bc, bodyA);
    ra = max(ra, bodyA);
    res = mix(res, fin * 1.05, pectA * 0.85);
    ra = max(ra, pectA * 0.85);
    res = mix(res, vec3(1.0), eyeW * bodyA);
    res = mix(res, vec3(0.02), eyeP * bodyA);
    res += vec3(1.0) * eyeH * bodyA;

    // far fish melt into the water
    res = mix(res, vec3(0.10, 0.35, 0.62), (1.0 - B.z) * 0.50);
    ra *= 0.55 + 0.45 * B.z;
    return vec4(clamp(res, 0.0, 1.0), ra);
}

// tiny bubbles rising through the water
float bubbles(vec2 px) {
    float a = 0.0;
    for (int i = 0; i < 10; i++) {
        float fi = float(i);
        float hx = hash(vec2(fi, 1.7));
        float hy = hash(vec2(fi, 9.1));
        float hs = hash(vec2(fi, 4.3));
        float r = 1.6 + hs * 3.0;
        float speed = 18.0 + hs * 30.0;
        float by = resolution.y - mod(time * speed + hy * resolution.y, resolution.y + 20.0) + 10.0;
        float bx = 60.0 + hx * (resolution.x - 80.0) + sin(time * 1.3 + fi * 2.1) * 6.0;
        float dd = distance(px, vec2(bx, by));
        a += smoothstep(r, r - 1.2, dd) * 0.18 + smoothstep(r + 0.8, r, dd) * smoothstep(r - 1.6, r - 0.4, dd) * 0.55;
    }
    return clamp(a, 0.0, 1.0);
}

// cava level at height y, mirrored so the bass sits in the vertical middle
float audioAt(float y) {
    float u = abs(y / resolution.y * 2.0 - 1.0);
    return textureLod(audio, vec2(u, 0.5), 0.0).r;
}
float smoothAudio(float y) {
    return audioAt(y - 70.0) * 0.10 + audioAt(y - 35.0) * 0.20 + audioAt(y) * 0.40
         + audioAt(y + 35.0) * 0.20 + audioAt(y + 70.0) * 0.10;
}

// neon colour loop: cyan -> violet -> pink -> cyan
vec3 neon(float t) {
    vec3 a = vec3(0.15, 0.95, 1.00);
    vec3 b = vec3(0.65, 0.45, 1.00);
    vec3 c = vec3(1.00, 0.40, 0.85);
    t = fract(t) * 3.0;
    if (t < 1.0) return mix(a, b, smoothstep(0.0, 1.0, t));
    if (t < 2.0) return mix(b, c, smoothstep(0.0, 1.0, t - 1.0));
    return mix(c, a, smoothstep(0.0, 1.0, t - 2.0));
}

// rounds the top corner of the water (quarter circle)
float capOffset(float y) {
    float r = min(capR, resolution.y * 0.5);
    if (r < 1.0 || y >= r) return 0.0;
    float k = r - y;
    return r - sqrt(max(r * r - k * k, 0.0));
}

// distance of the water surface from the panel edge at height y
float edgeAt(float y) {
    float e = edgeBase
            + sin(y * 0.020 + time * 1.1) * 4.0
            + sin(y * 0.047 - time * 1.7) * 2.2
            + sin(y * 0.011 + time * 0.6) * 5.0;
    float dy = abs(y - mouseY);
    e -= sin(dy * 0.10 - time * 7.0) * exp(-dy * 0.012) * 9.0 * hover;   // pointer ripple
    e -= smoothAudio(y) * audioAmp;                                      // music nudges the surface
    return max(e, 3.0) + capOffset(y);
}

void main() {
    vec2 px = qt_TexCoord0 * resolution;
    float x = mix(px.x, resolution.x - px.x, flip);

    float e = edgeAt(px.y);
    float slope = (edgeAt(px.y + 2.0) - edgeAt(px.y - 2.0)) * 0.25;
    float d = (e - x) / sqrt(1.0 + slope * slope);   // >0 outside, <0 inside the water
    float mask = 1.0 - smoothstep(-1.0, 1.0, d);
    if (mask < 0.002) {
        fragColor = vec4(0.0);
        return;
    }

    // deeper (darker) toward the screen edge
    float t = clamp(-d / (resolution.x - 20.0), 0.0, 1.0);
    vec3 cTop  = vec3(0.60, 0.85, 1.00);
    vec3 cMid  = vec3(0.20, 0.50, 0.85);
    vec3 cDeep = vec3(0.05, 0.15, 0.40);
    vec3 col = mix(cTop, cMid, smoothstep(0.0, 0.35, t));
    col = mix(col, cDeep, smoothstep(0.25, 1.0, t));

    float n  = noise(px * 0.020 + vec2(time * 0.10, time * 0.20));
    float n2 = noise(px * 0.050 - vec2(time * 0.15, 0.0));
    col += vec3(n * n2) * 0.25;

    if (fishCount > 0.5) {
        vec4 fishA[8] = vec4[8](fa0, fa1, fa2, fa3, fa4, fa5, fa6, fa7);
        vec4 fishB[8] = vec4[8](fb0, fb1, fb2, fb3, fb4, fb5, fb6, fb7);
        for (int i = 0; i < 8; i++) {
            if (float(i) >= fishCount) break;
            vec4 fr = drawFish(px, fishA[i], fishB[i]);
            col = mix(col, fr.rgb, fr.a);
        }
        col += vec3(0.80, 0.95, 1.00) * bubbles(px);
    }

    float lvl = smoothAudio(px.y);
    float shineLine = smoothstep(3.0, 0.0, abs(d));
    float rim = exp(d * 0.35);
    col += vec3(0.85, 0.97, 1.0) * (shineLine * 0.7 + rim * 0.35);
    col += vec3(0.20, 0.50, 0.60) * lvl * exp(d * 0.08);

    // neon equalizer bars growing out of the surface into the water
    if (barMax > 1.0) {
        float cell = 12.0;
        float id = floor(px.y / cell);
        float cy = (id + 0.5) * cell;
        float l = audioAt(cy);
        float vis = smoothstep(0.04, 0.12, l);
        float len = l * barMax;
        float dep = -d;
        float s0 = 8.0;
        vec2 q = vec2(dep - (s0 + len * 0.5), px.y - cy);
        vec2 dd = abs(q) - vec2(len * 0.5, 3.0) + 3.0;
        float sd = length(max(dd, 0.0)) + min(max(dd.x, dd.y), 0.0) - 3.0;
        vec3 bc = neon(px.y / resolution.y * 0.8 + time * 0.04);
        float fillA = smoothstep(0.8, -0.4, sd) * vis;
        float glowA = exp(-max(sd, 0.0) * 0.20) * 0.45 * vis;
        float tip = smoothstep(len - 8.0, len, dep - s0) * fillA;
        col = mix(col, bc, fillA * 0.9);
        col += bc * glowA + vec3(1.0) * tip * 0.5;
    }
    col = clamp(col, 0.0, 1.0);

    float alpha = clamp(0.68 + 0.22 * t + rim * 0.2, 0.0, 1.0) * mask;
    alpha *= smoothstep(0.0, max(topFade, 1.0), px.y);   // melts into the top bar
    fragColor = vec4(col * alpha, alpha) * qt_Opacity;   // premultiplied alpha
}

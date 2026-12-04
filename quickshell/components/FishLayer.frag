#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 origin;       // screen position of this window's top-left corner (px)
    vec2 resolution;
    vec4 ga0;
    vec4 ga1;
    vec4 ga2;
    vec4 ga3;
    vec4 ga4;
    vec4 ga5;
    vec4 ga6;
    vec4 ga7;
    vec4 gb0;
    vec4 gb1;
    vec4 gb2;
    vec4 gb3;
    vec4 gb4;
    vec4 gb5;
    vec4 gb6;
    vec4 gb7;
};

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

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


void main() {
    vec2 p = qt_TexCoord0 * resolution + origin;       // screen coordinates
    vec4 fishA[8] = vec4[8](ga0, ga1, ga2, ga3, ga4, ga5, ga6, ga7);
    vec4 fishB[8] = vec4[8](gb0, gb1, gb2, gb3, gb4, gb5, gb6, gb7);

    vec4 acc = vec4(0.0);
    for (int i = 0; i < 8; i++) {
        vec4 fr = drawFish(p, fishA[i], fishB[i]);
        acc.rgb = fr.rgb * fr.a + acc.rgb * (1.0 - fr.a);      // premultiplied "over"
        acc.a = fr.a + acc.a * (1.0 - fr.a);
    }
    fragColor = acc * qt_Opacity;
}

#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;       // corner radius in px, negative = a circle
    float borderW;      // frame width in px
    float borderA;      // 0..1 how visible the frame is (1 on the selected card)
    float dim;          // 0..1 darkens the picture
    vec2 resolution;
    vec4 borderColor;
};

layout(binding = 1) uniform sampler2D source;

float sdRoundRect(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    vec2 px = qt_TexCoord0 * resolution;
    vec2 b = resolution * 0.5;
    float r = radius < 0.0 ? min(b.x, b.y) : min(radius, min(b.x, b.y));
    float d = sdRoundRect(px - b, b, r);                 // < 0 inside the card
    float mask = 1.0 - smoothstep(-0.8, 0.8, d);

    vec4 col = texture(source, qt_TexCoord0);
    col.rgb *= (1.0 - dim);

    // frame just inside the edge
    float frame = smoothstep(-borderW - 0.8, -borderW + 0.8, d) * borderA;
    col = mix(col, vec4(borderColor.rgb, 1.0), frame);

    fragColor = col * mask * qt_Opacity;                  // premultiplied alpha
}

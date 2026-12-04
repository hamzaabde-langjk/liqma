#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(binding = 1) uniform sampler2D source;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    vec2 resolution;
    vec2 mousePos;
    float influence;
};

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 pixel = uv * resolution;
    
    float dist = distance(pixel, mousePos);
    float strength = influence * exp(-dist * 0.03);
    
    float wave = sin(dist * 0.2 - time * 10.0) * strength * 0.05;
    
    vec2 dir = normalize(pixel - mousePos + vec2(0.001));
    vec2 offset = dir * wave;
    
    offset.x += sin(uv.y * 15.0 + time * 2.0) * 0.003;
    offset.y += cos(uv.x * 20.0 + time * 2.5) * 0.003;
    
    vec2 distortedUv = uv + offset;
    distortedUv = clamp(distortedUv, 0.0, 1.0);
    
    vec4 color = texture(source, distortedUv);
    
    vec3 glow = vec3(0.4, 0.8, 1.0) * strength * 0.4;
    color.rgb += glow * color.a;
    
    fragColor = color * qt_Opacity;
}

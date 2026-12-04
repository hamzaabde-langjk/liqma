#version 440

layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;

layout(std140, binding=0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    vec2 resolution;
    float barHeight;
    float dripCount;
    float gravity;
};

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void main() {
    vec2 pixel = vec2(qt_TexCoord0.x * resolution.x, qt_TexCoord0.y * resolution.y);
    
    float startY = barHeight;
    
    // لا نرسم فوق الشريط
    if (pixel.y < startY) {
        fragColor = vec4(0.0, 0.0, 0.0, 0.0);
        return;
    }
    
    float water = 0.0;
    
    // قطرات
    for (float i = 0.0; i < 12.0; i++) {
        if (i >= dripCount) break;
        
        float rnd = hash(vec2(i, 1.0));
        float xPos = rnd * resolution.x;
        float phase = rnd * 8.0;
        float cycleTime = mod(time * 0.6 + phase, 6.0);
        float dropY = startY + cycleTime * cycleTime * gravity * 25.0;
        float size = 12.0 + hash(vec2(i, 2.0)) * 20.0;
        
        vec2 d = pixel - vec2(xPos, dropY);
        d.y /= 1.5;
        water += (size * size) / (dot(d, d) + 1.0);
        
        // ذيل
        if (pixel.y >= startY && pixel.y <= dropY) {
            float dy = dropY - pixel.y;
            float dx = abs(pixel.x - xPos);
            float tailThickness = max(6.0 * (1.0 - (pixel.y - startY) / (dropY - startY + 1.0)), 1.0);
            float wobble = sin(pixel.y * 0.08 + time * 3.0 + rnd * 6.28) * 2.0;
            dx -= wobble;
            water += 40.0 / (dx * dx / tailThickness + 1.0) * (dy / (dropY - startY + 1.0));
        }
    }
    
    // قطرات صغيرة
    for (float i = 0.0; i < 6.0; i++) {
        if (i >= dripCount * 0.5) break;
        float rnd = hash(vec2(i + 50.0, 7.0));
        float xPos = rnd * resolution.x;
        float cycleTime = mod(time * 0.4 + rnd * 5.0, 5.0);
        float dropY = startY + cycleTime * cycleTime * gravity * 20.0;
        float size = 8.0 + hash(vec2(i, 8.0)) * 15.0;
        
        vec2 d = pixel - vec2(xPos, dropY);
        d.y /= 2.0;
        water += (size * size) / (dot(d, d) + 1.0);
    }
    
    float alpha = smoothstep(0.7, 1.8, water);
    
    // ألوان ماء حقيقي
    vec3 waterEdge = vec3(0.6, 0.9, 1.0);
    vec3 waterMid = vec3(0.15, 0.45, 0.8);
    vec3 waterDeep = vec3(0.02, 0.1, 0.3);
    
    vec3 color = mix(waterDeep, waterMid, smoothstep(0.7, 1.5, water));
    color = mix(color, waterEdge, smoothstep(1.5, 3.0, water));
    
    float highlight = pow(smoothstep(2.0, 5.0, water), 3.0);
    color += highlight * 0.6;
    
    fragColor = vec4(color, alpha * 0.85) * qt_Opacity;
}

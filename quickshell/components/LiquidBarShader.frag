#version 440

layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;

layout(std140, binding=0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    vec2 resolution;
    vec2 mousePos;
    float mouseInfluence;   // 0 = لا تفاعل، 1 = سحب قوي
    float waveAmp;
    vec2 dragOffset;        // إزاحة بسبب السحب
};

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// موجات متعددة الطبقات
float waves(vec2 uv, float t) {
    float w = 0.0;
    w += sin(uv.x * 8.0 + t * 2.0) * 0.5;
    w += sin(uv.x * 15.0 - t * 1.5) * 0.3;
    w += sin(uv.x * 25.0 + t * 3.0) * 0.2;
    w += sin(uv.x * 40.0 - t * 2.5) * 0.1;
    return w;
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 pixel = uv * resolution;
    
    // المسافة من الماوس
    float mouseDist = distance(pixel, mousePos);
    
    // تأثير الماوس على السطح
    float mouseEffect = mouseInfluence * exp(-mouseDist * 0.01);
    
    // ===== طبقة 1: سطح الماء العلوي (الحدود) =====
    // الموجة الأساسية + تأثير الماوس
    float topWave = waves(uv, time) * waveAmp;
    topWave += sin(uv.x * 20.0 + time * 5.0) * mouseEffect * 15.0;
    
    // موقع سطح الماء (من الأعلى)
    float waterTop = 0.15 + topWave * 0.05;
    
    // ===== طبقة 2: إزاحة السحب =====
    vec2 draggedUv = uv;
    draggedUv.y -= dragOffset.y * 0.001;
    draggedUv.x += dragOffset.x * 0.001;
    
    // ===== حساب وجود الماء =====
    // الماء من waterTop إلى الأسفل
    float inWater = smoothstep(waterTop - 0.02, waterTop + 0.02, draggedUv.y);
    
    // ===== ألوان الماء =====
    // تدرج عمودي
    float depth = (draggedUv.y - waterTop) / (1.0 - waterTop);
    depth = clamp(depth, 0.0, 1.0);
    
    vec3 shallow = vec3(0.4, 0.75, 0.95);     // فاتح
    vec3 mid = vec3(0.15, 0.5, 0.85);          // متوسط
    vec3 deep = vec3(0.05, 0.15, 0.4);         // عميق
    
    vec3 waterColor = mix(shallow, mid, depth * 2.0);
    waterColor = mix(waterColor, deep, max(depth - 0.5, 0.0) * 2.0);
    
    // ===== تأثير الماوس على اللون =====
    waterColor += vec3(0.3, 0.6, 0.9) * mouseEffect * 0.5;
    
    // ===== لمعان السطح =====
    float surfaceHighlight = smoothstep(0.02, 0.0, abs(draggedUv.y - waterTop));
    waterColor += vec3(1.0, 1.0, 1.0) * surfaceHighlight * 0.6;
    
    // ===== الفقاعات =====
    float bubbles = 0.0;
    for (float i = 0.0; i < 15.0; i++) {
        float rnd1 = hash(vec2(i, 1.0));
        float rnd2 = hash(vec2(i, 2.0));
        
        vec2 bubblePos = vec2(rnd1, 0.2 + rnd2 * 0.7);
        // حركة صعود
        bubblePos.y = mod(bubblePos.y - time * 0.05 + 1.0, 1.0);
        
        float d = distance(draggedUv, bubblePos);
        float bubbleSize = 0.003 + rnd2 * 0.008;
        bubbles += smoothstep(bubbleSize, 0.0, d);
    }
    
    waterColor += vec3(0.8, 0.95, 1.0) * bubbles * 0.4;
    
    // ===== الشفافية =====
    // الماء شفاف في الأعلى، أكثر عتامة في الأسفل
    float alpha = inWater * (0.3 + depth * 0.5);
    
    // ===== تأثير الحدود (سطح لامع) =====
    float edge = smoothstep(0.005, 0.0, abs(draggedUv.y - waterTop));
    alpha = max(alpha, edge * 0.9);
    
    fragColor = vec4(waterColor, alpha * qt_Opacity);
}

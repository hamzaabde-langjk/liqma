#version 440

layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;

layout(std140, binding=0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    vec2 resolution;
    float dripCount;
    float gravity;
};

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void main() {
    // ✅ الاتجاه الصحيح
    vec2 pixel = vec2(qt_TexCoord0.x * resolution.x, qt_TexCoord0.y * resolution.y);
    
    float water = 0.0;
    
    for (float i = 0.0; i < 10.0; i++) {
        if (i >= dripCount) break;
        
        float rnd = hash(vec2(i, 1.0));
        float xPos = rnd * resolution.x;
        
        float cycleTime = mod(time * 0.5 + rnd * 5.0, 5.0);
        float dropY = cycleTime * cycleTime * gravity * 40.0;
        
        float size = 20.0 + hash(vec2(i, 2.0)) * 30.0;
        float dist = distance(pixel, vec2(xPos, dropY));
        
        water += (size * size) / (dist * dist + 1.0);
    }
    
    for (float i = 0.0; i < 10.0; i++) {
        if (i >= dripCount * 0.5) break;
        
        float rnd = hash(vec2(i, 3.0));
        float xPos = rnd * resolution.x;
        float cycleTime = mod(time * 0.5 + rnd * 5.0, 5.0);
        float dropY = cycleTime * cycleTime * gravity * 40.0;
        
        if (pixel.y < dropY) {
            float dx = abs(pixel.x - xPos);
            float threadWidth = 5.0 + sin(pixel.y * 0.05 + time * 2.0) * 2.0;
            water += 30.0 / (dx * dx / threadWidth + 1.0);
        }
    }
    
    float alpha = smoothstep(0.8, 2.0, water);
    
    // ✅ ألوان أغمق وأكثر واقعية
   // ماء شفاف بلا لون
   vec3 waterDeep = vec3(0.0, 0.0, 0.0);
   vec3 waterMid = vec3(0.3, 0.6, 0.8);
   vec3 waterBright = vec3(0.9, 0.95, 1.0);    
    vec3 waterColor = mix(waterDeep, waterMid, smoothstep(0.8, 1.5, water));
    waterColor = mix(waterColor, waterBright, smoothstep(1.5, 3.0, water));
    
    float highlight = pow(smoothstep(2.0, 4.0, water), 3.0);
    waterColor += highlight * 0.5;
    
    fragColor = vec4(waterColor, alpha) * qt_Opacity;
}

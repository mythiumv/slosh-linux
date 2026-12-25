#version 440
#extension GL_GOOGLE_include_directive : enable
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
// Step 2: blur it, once along each axis
#include "shapes.glsl"
layout(binding = 1) uniform sampler2D source;
void main() {
    float sum = 0.0, weight = 0.0;
    int reach = int(ceil(sigma * 3.0));
    for (int i = -reach; i <= reach; i++) {
        float w = exp(-0.5 * float(i * i) / (sigma * sigma));
        sum += w * texture(source, qt_TexCoord0 + way * float(i) / size).a;
        weight += w;
    }
    fragColor = vec4(sum / weight);
}

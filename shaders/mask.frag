#version 440
#extension GL_GOOGLE_include_directive : enable
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
// Step 1: all shapes as one flat mask
#include "shapes.glsl"
void main() { fragColor = vec4(clamp(0.5 - shapes(qt_TexCoord0 * size), 0.0, 1.0)); }

#version 440
#extension GL_GOOGLE_include_directive : enable
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
// Step 3: sharpen the blur again. Shapes that came close have grown a liquid
// neck, while straight edges end up where they were.
#include "shapes.glsl"
layout(binding = 1) uniform sampler2D source;
vec4 over(vec4 top, vec4 under) { return top + under * (1.0 - top.a); }
vec4 premultiply(vec4 c, float a) { return vec4(c.rgb * c.a, c.a) * a; }
void main() {
    vec2 p = qt_TexCoord0 * size;
    float hard = shapes(p);
    // The steepest slope of the blurred edge becomes a one pixel ramp
    float d = sigma > 0.4 ? (0.5 - texture(source, qt_TexCoord0).a) * sigma * 2.5066 : hard;
    float inside = clamp(0.5 - d, 0.0, 1.0);
    float along = vertical > 0.5 ? qt_TexCoord0.y : qt_TexCoord0.x;
    vec4 color = premultiply(mix(pillA, pillB, along), inside);
    color.rgb += sheen * smoothstep(-14.0, 0.0, hard) * (1.0 - qt_TexCoord0.y) * 0.35 * color.a;
    if (blob.z > 0.5) color = over(premultiply(blobColor, clamp(0.5 - box(p, blob), 0.0, 1.0)), color);
    if (borderWidth > 0.0)
        color = over(premultiply(borderColor, inside * clamp(d + borderWidth + 0.5, 0.0, 1.0)), color);
    if (glow > 0.0) color = over(color, premultiply(glowColor, exp(-max(hard, 0.0) * 3.0 / glow) * (1.0 - inside)));
    fragColor = color * qt_Opacity;
}

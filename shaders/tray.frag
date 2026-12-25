#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
// A tray icon, cropped to what is drawn in it and shrunk without shimmer
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float low;          // Darkest and brightest tone in the icon
    float high;
    float single;       // 1 draws it in one color
    float saturation;
    float taps;         // 1 takes 16 samples per pixel, for big pictures
    vec2 shift;         // Where the crop starts, 0 to 1
    vec2 part;          // How much of the picture it covers
    vec2 size;
    vec4 ink;
};
layout(binding = 1) uniform sampler2D source;
vec4 look(vec2 at) {
    vec2 uv = shift + at * part;
    return any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0))) ? vec4(0.0) : texture(source, uv);
}
void main() {
    vec4 c = vec4(0.0);
    if (taps > 0.5) {
        for (int y = 0; y < 4; y++) for (int x = 0; x < 4; x++)
            c += look(qt_TexCoord0 + (vec2(float(x), float(y)) - 1.5) / 4.0 / size);
        c /= 16.0;
    } else c = look(qt_TexCoord0);
    float gray = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));
    if (single > 0.5) {
        // Bright parts become solid, dark ones a faint backing. One flat tone is all solid.
        float tone = c.a > 0.001 ? gray / c.a : 0.0;
        float solid = high - low < 0.06 ? 1.0 : mix(0.3, 1.0, smoothstep(0.1, 0.9, (tone - low) / (high - low)));
        fragColor = vec4(ink.rgb, 1.0) * ink.a * c.a * solid * qt_Opacity;
    } else fragColor = vec4(mix(vec3(gray), c.rgb, saturation), c.a) * qt_Opacity;
}

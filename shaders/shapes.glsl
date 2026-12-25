layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float corner;       // Largest corner radius
    float borderWidth;
    float sheen;        // 0 to 1, light along the top edge
    float glow;         // Glow reach in pixels
    float count;
    float vertical;     // Gradient direction
    float sigma;        // Goo: how far the shapes are blurred, in pixels
    vec2 size;
    vec2 way;           // Blur direction
    vec4 pillA;
    vec4 pillB;
    vec4 blobColor;
    vec4 borderColor;
    vec4 glowColor;
    vec4 blob;          // Center x, center y, half width, half height
    vec4 s0; vec4 s1; vec4 s2; vec4 s3; vec4 s4; vec4 s5;
    vec4 s6; vec4 s7; vec4 s8; vec4 s9; vec4 s10; vec4 s11;
};

float box(vec2 p, vec4 s) {
    float r = min(min(s.z, s.w), corner);
    vec2 q = abs(p - s.xy) - s.zw + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float add(float d, vec2 p, vec4 s, float index) {
    return index < count && s.z > 0.5 && s.w > 0.5 ? min(d, box(p, s)) : d;
}

// Distance to every pill, and to the background that travels around the blob
float shapes(vec2 p) {
    float d = 1e5;
    d = add(d, p, s0, 0.0);  d = add(d, p, s1, 1.0);  d = add(d, p, s2, 2.0);
    d = add(d, p, s3, 3.0);  d = add(d, p, s4, 4.0);  d = add(d, p, s5, 5.0);
    d = add(d, p, s6, 6.0);  d = add(d, p, s7, 7.0);  d = add(d, p, s8, 8.0);
    d = add(d, p, s9, 9.0);  d = add(d, p, s10, 10.0); d = add(d, p, s11, 11.0);
    return blob.z > 0.5 ? min(d, box(p, vec4(blob.xy, blob.zw + 4.0))) : d;
}

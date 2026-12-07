#version 440
// Flat graphic fields from the video, drawn procedurally so they cost nothing to keep around:
// 0 dot matrix, 1 tick field with small triangles, 2 checker, 3 triangle tiles, 4 ordered dither ramp.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float kind;
    float cell;
    float seed;
    vec2 size;
    vec4 fg;
    vec4 bg;
};

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 17.0) * 43758.5453); }

float bayer4(vec2 p) {
    ivec2 i = ivec2(mod(p, 4.0));
    int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
    return (float(m[i.y * 4 + i.x]) + 0.5) / 16.0;
}

void main() {
    vec2 px = qt_TexCoord0 * size;
    vec2 g = px / cell;
    vec2 id = floor(g);
    vec2 f = fract(g);
    float on = 0.0;
    int k = int(kind + 0.5);
    if (k == 0) {
        on = step(length(f - 0.5), 0.22);
    } else if (k == 1) {
        float d = abs(f.x - f.y);                              // a short diagonal tick per cell
        on = step(d, 0.06) * step(0.25, f.x) * step(f.x, 0.75);
        // now and then a small solid triangle instead of a tick
        if (hash(id) > 0.86) on = step(abs(f.x - 0.5) * 2.0, (0.8 - f.y) * 1.6) * step(0.2, f.y);
    } else if (k == 2) {
        on = mod(id.x + id.y, 2.0);
    } else if (k == 3) {
        float h = hash(id);
        float t = h > 0.5 ? step(f.x, f.y) : step(f.y, 1.0 - f.x);
        on = t;
    } else {
        float ramp = qt_TexCoord0.y;                            // dark at the top, full at the bottom
        on = step(bayer4(floor(px / max(cell, 1.0))), ramp);
    }
    fragColor = mix(bg, fg, on) * qt_Opacity;
}

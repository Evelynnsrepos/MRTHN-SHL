#version 440
// Pixel-block dissolve: blocks appear in a hashed order biased top-to-bottom (scan feel).
// progress 0 = hidden, 1 = fully shown. Blocks near the threshold flash in `edge`.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float block;
    vec2 size;
    vec4 edge;
};
layout(binding = 1) uniform sampler2D source;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void main() {
    vec2 cells = max(size / max(block, 1.0), vec2(1.0));
    vec2 cell = floor(qt_TexCoord0 * cells);
    float order = mix(hash(cell), cell.y / cells.y, 0.35);
    float p = progress * 1.12;
    vec4 c = texture(source, qt_TexCoord0);
    if (order > p) { fragColor = vec4(0.0); return; }
    if (order > p - 0.12) { fragColor = vec4(edge.rgb * edge.a, edge.a) * qt_Opacity; return; }
    fragColor = c * qt_Opacity;
}

#version 440
// Static scanline overlay (no source). Drawn once; costs nothing until the item changes.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float strength;
    float spacing;
    vec2 size;
};

void main() {
    float y = qt_TexCoord0.y * size.y;
    float line = step(spacing - 1.0, mod(y, spacing));
    fragColor = vec4(0.0, 0.0, 0.0, strength * line) * qt_Opacity;
}

#version 440
// Horizontal slice offset + RGB split. amount 0 = clean; a short burst reads as a "hit".
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float amount;
    float seed;
    vec2 size;
};
layout(binding = 1) uniform sampler2D source;

float hash(float n) { return fract(sin(n * 91.345 + seed * 47.13) * 43758.5453); }

void main() {
    float bands = floor(size.y / 6.0) + 1.0;
    float band = floor(qt_TexCoord0.y * bands);
    float shift = hash(band) > 0.62 ? (hash(band + 7.0) - 0.5) * 0.12 * amount : 0.0;
    vec2 uv = vec2(qt_TexCoord0.x + shift, qt_TexCoord0.y);
    float split = 0.006 * amount;
    vec4 g = texture(source, uv);
    float r = texture(source, uv + vec2(split, 0.0)).r;
    float b = texture(source, uv - vec2(split, 0.0)).b;
    fragColor = vec4(r, g.g, b, g.a) * qt_Opacity;
}

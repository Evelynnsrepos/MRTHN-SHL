#version 440
// The settings pictures: shot with red, green and blue as main, accent and text on black; put the real colors in.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 cBg;
    vec4 cMain;
    vec4 cAccent;
    vec4 cInk;
};
layout(binding = 1) uniform sampler2D source;
void main() {
    vec3 k = texture(source, qt_TexCoord0).rgb;
    float w = min(k.r, min(k.g, k.b));                  // white paper stays white
    k -= w;
    k /= max(1.0, k.r + k.g + k.b + w);
    vec3 c = w * vec3(0.95) + k.r * cMain.rgb + k.g * cAccent.rgb + k.b * cInk.rgb + (1.0 - k.r - k.g - k.b - w) * cBg.rgb;
    fragColor = vec4(c, 1.0) * qt_Opacity;
}

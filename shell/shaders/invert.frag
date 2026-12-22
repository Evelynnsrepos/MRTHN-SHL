#version 440
// Repaints a widget for a solid bar: whatever stands out from the shell's background becomes `ink`,
// whatever is the background becomes see-through (so dark text on a filled chip shows the bar).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 ink;
    vec4 bg;
};
layout(binding = 1) uniform sampler2D source;
void main() {
    vec4 s = texture(source, qt_TexCoord0);
    vec3 c = s.a > 0.0 ? s.rgb / s.a : s.rgb;
    float a = s.a * smoothstep(0.05, 0.35, distance(c, bg.rgb)) * qt_Opacity;
    fragColor = vec4(ink.rgb * a, a);
}

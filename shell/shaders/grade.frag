#version 440
// Wallpaper edits: hue, saturation, warmth, a color look, contrast, then dim or brighten. All zeros = the picture as it is.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float hue;          // radians
    float saturation;   // the rest: -1 to 1
    float warmth;
    float contrast;
    float brightness;
    float look;         // position in features.js SCHEMA.wallpaper.color.choices
    float strength;     // 0 to 1
    vec4 cBg;
    vec4 cMain;
    vec4 cAccent;
    vec4 cInk;
};
layout(binding = 1) uniform sampler2D source;
float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
// shadows to a, highlights to b, whichever way round is darker
vec3 duo(vec3 a, vec3 b, float l) { return luma(a) <= luma(b) ? mix(a, b, l) : mix(b, a, l); }
void main() {
    vec4 t = texture(source, qt_TexCoord0);
    vec3 k = t.rgb / max(t.a, 0.0001);
    vec3 n = vec3(0.57735);
    k = k * cos(hue) + cross(n, k) * sin(hue) + n * dot(n, k) * (1.0 - cos(hue));
    k = mix(vec3(luma(k)), k, 1.0 + saturation);
    k = clamp(k * vec3(1.0 + 0.25 * warmth, 1.0, 1.0 - 0.25 * warmth), 0.0, 1.0);
    float l = luma(k);
    vec3 c = k;
    if (look > 4.5) c = 1.0 - k;
    else if (look > 3.5) c = duo(cMain.rgb, cAccent.rgb, l);
    else if (look > 2.5) {
        bool light = luma(cBg.rgb) > luma(cInk.rgb);
        vec3 lo = light ? cInk.rgb : cBg.rgb, hi = light ? cBg.rgb : cInk.rgb;
        c = l < 0.5 ? mix(lo, cMain.rgb, l * 2.0) : mix(cMain.rgb, hi, l * 2.0 - 1.0);
    }
    else if (look > 1.5) c = mix(vec3(0.07, 0.04, 0.02), vec3(1.0, 0.91, 0.76), l);
    else if (look > 0.5) c = vec3(l);
    k = mix(k, c, strength);
    k = clamp((k - 0.5) * (contrast < 0.0 ? 1.0 + 0.9 * contrast : 1.0 + 2.0 * contrast) + 0.5, 0.0, 1.0);
    k = brightness < 0.0 ? k * (1.0 + brightness) : pow(k, vec3(1.0 / (1.0 + 1.5 * brightness)));
    fragColor = vec4(k * t.a, t.a) * qt_Opacity;
}

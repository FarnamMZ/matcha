// composite4: picks what is bright enough to glow
#include "/lib/common.glsl"
in vec2 uv;
/* RENDERTARGETS: 3 */
layout(location = 0) out vec4 outColor;
void main() {
    vec3 c = texture(colortex0, uv).rgb;
    float l = max(c.r, max(c.g, c.b));
    outColor = vec4(min(c, 6.0) * smoothstep(0.85, 1.8, l), 1.0);
}

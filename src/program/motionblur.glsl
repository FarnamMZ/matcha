// composite3: motion blur
#include "/lib/common.glsl"
in vec2 uv;
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;
void main() {
    vec3 c = texture(colortex0, uv).rgb;
    float d = texture(depthtex0, uv).x;
    if (d > 0.56) {
        vec2 v = (uv - reproject(uv, d)) * 0.5 * MOTION_BLUR_STRENGTH * clamp(0.0167 / max(frameTime, 0.001), 0.25, 60.0);
        v *= min(1.0, 0.05 / max(length(v), 1e-5));
        #ifdef MOTION_BLUR_NOISE
            float j = screenNoise(gl_FragCoord.xy) - 0.5;
        #else
            float j = 0.0;
        #endif
        if (length(v / pixel()) > 0.5) {
            float w = 1.0;
            for (int i = -4; i <= 4; i++) {
                vec2 q = uv + v * (float(i) + j) / 4.0;
                if (q != clamp(q, 0.0, 1.0) || textureLod(depthtex0, q, 0.0).x < 0.56) continue;
                c += textureLod(colortex0, q, 0.0).rgb; w += 1.0;
            }
            c /= w;
        }
    }
    outColor = vec4(c, 1.0);
}

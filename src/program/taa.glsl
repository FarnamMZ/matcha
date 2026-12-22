// composite2: temporal anti-aliasing
#include "/lib/common.glsl"
in vec2 uv;
/* RENDERTARGETS: 0,5 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outHistory;
vec3 squash(vec3 c) { return c / (1.0 + luma(c)); }
vec3 unsquash(vec3 c) { return c / max(1.0 - luma(c), 0.001); }
void main() {
    vec2 px = pixel();
    vec3 now = squash(texture(colortex0, uv).rgb);
    vec3 m1 = now, m2 = now * now;
    float d = texture(depthtex0, uv).x;
    for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) {
        if (x == 0 && y == 0) continue;
        vec3 s = squash(textureLod(colortex0, uv + vec2(x, y) * px, 0.0).rgb);
        m1 += s; m2 += s * s;
        d = min(d, textureLod(depthtex0, uv + vec2(x, y) * px, 0.0).x);
    }
    m1 /= 9.0;
    vec3 dev = sqrt(max(m2 / 9.0 - m1 * m1, 0.0)) * 1.25;
    vec2 q = d < 0.56 ? uv : reproject(uv, d);
    vec3 old = clamp(texture(colortex5, q).rgb, m1 - dev, m1 + dev);
    float keep = q == clamp(q, 0.0, 1.0) ? mix(0.90, 0.70, saturate(length((q - uv) / px) * 0.08)) : 0.0;
    vec3 c = mix(now, old, keep);
    if (any(isnan(c)) || any(isinf(c))) c = now;
    outColor = vec4(unsquash(c), 1.0);
    outHistory = vec4(c, 1.0);
}

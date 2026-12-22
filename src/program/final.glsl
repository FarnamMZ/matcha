// final: edge smoothing, channel mixing, single-colour lens, film grain, vignette
#include "/lib/common.glsl"
in vec2 uv;
layout(location = 0) out vec4 outColor;
float lum(vec2 o) { return luma(textureLod(colortex0, uv + o, 0.0).rgb); }
vec3 smoothEdges(vec3 c) {
    vec2 px = pixel();
    float m = luma(c), n = lum(vec2(0, px.y)), s = lum(vec2(0, -px.y)), e = lum(vec2(px.x, 0)), w = lum(vec2(-px.x, 0));
    float lo = min(m, min(min(n, s), min(e, w))), hi = max(m, max(max(n, s), max(e, w)));
    if (hi - lo < max(0.035, hi * 0.11)) return c;
    float ne = lum(px), sw = lum(-px), nw = lum(vec2(-px.x, px.y)), se = lum(vec2(px.x, -px.y));
    vec2 along = vec2((sw + se + 2.0 * s) - (nw + ne + 2.0 * n), (nw + sw + 2.0 * w) - (ne + se + 2.0 * e));
    along /= max(min(abs(along.x), abs(along.y)) + 0.03, 1e-4);
    along = clamp(along, -7.0, 7.0) * px;
    vec3 a = 0.5 * (textureLod(colortex0, uv - along / 6.0, 0.0).rgb + textureLod(colortex0, uv + along / 6.0, 0.0).rgb);
    vec3 b = 0.5 * a + 0.25 * (textureLod(colortex0, uv - along * 0.5, 0.0).rgb + textureLod(colortex0, uv + along * 0.5, 0.0).rgb);
    lo = min(lo, min(min(ne, sw), min(nw, se))); hi = max(hi, max(max(ne, sw), max(nw, se)));
    float l = luma(b);
    return l < lo || l > hi ? a : b;
}
void main() {
    vec3 c = texture(colortex0, uv).rgb;
    #if AA == 1
        c = smoothEdges(c);
    #endif
    #if AA == 2 // give back the sharpness that averaging frames takes away
        vec2 px = pixel();
        vec3 around = (textureLod(colortex0, uv + vec2(px.x, 0), 0.0).rgb + textureLod(colortex0, uv - vec2(px.x, 0), 0.0).rgb
                     + textureLod(colortex0, uv + vec2(0, px.y), 0.0).rgb + textureLod(colortex0, uv - vec2(0, px.y), 0.0).rgb) * 0.25;
        c = saturate(c + clamp(c - around, -0.08, 0.08) * 0.45);
    #endif
    c = c.SWIZZLE;
    #ifdef MONO
        c = mix(c, vec3(MONO_R, MONO_G, MONO_B) / 255.0 * luma(c) * 1.15, MONO_A);
    #endif
    #ifdef FILM_GRAIN
        c += (hash13(vec3(gl_FragCoord.xy, float(frameCounter % 64))) - 0.5) * 0.10 * GRAIN_STRENGTH * (1.0 - luma(c) * 0.6);
    #endif
    c *= 1.0 - VIGNETTE * smoothstep(0.35, 1.0, length(uv - 0.5) * 1.35);
    c += (screenNoise(gl_FragCoord.xy) - 0.5) / 255.0; // hides colour steps in smooth skies
    outColor = vec4(c, 1.0);
}

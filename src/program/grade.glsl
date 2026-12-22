// composite5: glow, wobble, night vision of the eye, tone curve and colour
#include "/lib/common.glsl"
const bool colortex3MipmapEnabled = true;
in vec2 uv;
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;

vec3 smoothLod(vec2 p, float lod) { // blurs the visible squares of small mip levels
    vec2 s = exp2(lod) * pixel() * 0.5;
    return 0.25 * (textureLod(colortex3, p + s, lod).rgb + textureLod(colortex3, p - s, lod).rgb
                 + textureLod(colortex3, p + vec2(s.x, -s.y), lod).rgb + textureLod(colortex3, p - vec2(s.x, -s.y), lod).rgb);
}
vec3 curve(vec3 c) {
    #if TONEMAP == 0
        return toDisplay(min(c, 1.0));
    #elif TONEMAP == 1 // Soft: true colours, only the brightest part is rolled off
        vec3 x = max(c - 0.55, 0.0);
        return toDisplay(min(c, 0.55) + 0.45 * (1.0 - exp(-x / 0.45)));
    #elif TONEMAP == 2 // Film
        c *= 0.75;
        return toDisplay(saturate(c * (2.51 * c + 0.03) / (c * (2.43 * c + 0.59) + 0.14)));
    #elif TONEMAP == 3 // Pastel: lifted shadows, gentle light
        c = toDisplay(c / (c * 0.55 + 0.75));
        return mix(c, vec3(1.0), 0.08);
    #else // Comic: strong contrast and few brightness steps
        vec3 d = toDisplay(min(c, 1.0));
        float l = max(luma(d), 0.001), steps = 7.0, t = l * steps;
        float q = (floor(t) + smoothstep(0.35, 0.65, fract(t))) / steps;
        return d * q / l;
    #endif
}
void main() {
    vec2 p = uv;
    float t = frameTimeCounter;
    #ifdef UNDERWATER_REFRACTION
        if (isEyeInWater == 1) p += vec2(sin(uv.y * 14.0 + t * 2.0 * UNDERWATER_SPEED), cos(uv.x * 11.0 + t * 1.6 * UNDERWATER_SPEED)) * 0.004 * UNDERWATER_AMOUNT;
    #endif
    #if defined NETHER && defined NETHER_HEAT
        if (isEyeInWater == 0) p += vec2(sin(uv.y * 30.0 + t * 3.0 * HEAT_SPEED) * 0.6, sin(uv.x * 24.0 + uv.y * 16.0 - t * 4.0 * HEAT_SPEED))
            * 0.0045 * HEAT_AMOUNT * smoothstep(4.0, 40.0, viewDistance(texture(depthtex0, uv).x));
    #endif
    p = clamp(p, pixel(), 1.0 - pixel());
    vec3 c = texture(colortex0, p).rgb;
    if (isEyeInWater == 1) { // water swallows red first
        #if WATER_COLOR == 0
            vec3 w = toLinear(fogColor);
        #else
            vec3 w = rgb255(WATER_R, WATER_G, WATER_B);
        #endif
        c *= mix(vec3(1.0), w / max(max(w.r, w.g), max(w.b, 0.01)), 0.22 + 0.28 * (1.0 - exp(-viewDistance(texture(depthtex0, p).x) * 0.06)));
    }
    #ifdef BLOOM
        vec3 b = vec3(0.0);
        for (int i = 2; i <= 6; i++) b += smoothLod(p, float(i)) * (1.0 - float(i) * 0.09);
        c += b / 3.2 * 0.55 * BLOOM_STRENGTH;
    #endif
    #ifdef NIGHT_EYE
        float l = luma(c);
        float amount = NIGHT_EYE_AMOUNT;
        // by day, deep water is dark but keeps its blue
        if (isEyeInWater == 0 && IS_MAT(texture(colortex1, p).w, MAT_WATER)) amount *= 1.0 - smoothstep(-0.08, 0.22, worldDir(sunPosition).y);
        c = mix(c, l * vec3(0.72, 0.98, 1.60), amount * (1.0 - smoothstep(0.0, 0.045, l)) * (1.0 - nightVision));
    #endif
    c *= mix(vec3(1.0), vec3(1.10, 1.0, 0.78), WARMTH);
    c = curve(max(c * EXPOSURE, 0.0));
    float g = luma(c);
    float spread = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
    c = mix(vec3(g), c, SATURATION * (1.0 + (VIBRANCE - 1.0) * (1.0 - spread)));
    c = saturate((c - 0.5) * CONTRAST + 0.5);
    outColor = vec4(c, 1.0);
}

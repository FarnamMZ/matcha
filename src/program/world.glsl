// deferred1: finishes the solid world - sky, soft shade, outlines and fog - before glass and water are drawn on top
#include "/lib/common.glsl"
#include "/lib/sky.glsl"
#include "/lib/fog.glsl"
#include "/lib/ink.glsl"
in vec2 uv;
/* RENDERTARGETS: 0,4 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outCopy;

float inkWorld(float depth, out float d) { // d: distance of the nearest thing the line belongs to
    vec2 s = inkStep();
    vec2 o[4] = vec2[4](vec2(s.x, 0.0), vec2(0.0, s.y), s * 0.75, vec2(s.x, -s.y) * 0.75);
    float mid = invZ(depth), dist = 1.0 / mid;
    vec4 data = texture(colortex1, uv);
    vec3 n = unpackNormal(data.xy);
    d = dist;
    float line = 0.0, crease = 0.0, text = float(IS_MAT(data.w, MAT_TEXT)), nearest = mid;
    for (int i = 0; i < 4; i++) {
        float a = invZ(textureLod(depthtex0, uv + o[i], 0.0).x), b = invZ(textureLod(depthtex0, uv - o[i], 0.0).x);
        vec4 da = textureLod(colortex1, uv + o[i], 0.0), db = textureLod(colortex1, uv - o[i], 0.0);
        text = max(text, max(float(IS_MAT(da.w, MAT_TEXT)), float(IS_MAT(db.w, MAT_TEXT))));
        nearest = max(nearest, max(a, b));
        float limit = jumpLimit(1.0 / max(mid, max(a, b)));
        line = max(line, smoothstep(limit, limit * 1.6, jump(mid, a, b)));
        #if CEL_INNER_ON == 1
            float bend = 1.0 - min(dot(unpackNormal(da.xy), unpackNormal(db.xy)), 1.0);
            if (da.w > 0.1 && db.w > 0.1 && !IS_MAT(data.w, MAT_PLANT)) crease = max(crease, smoothstep(0.25, 0.5, bend));
        #endif
    }
    if (text > 0.5) return 0.0;
    d = 1.0 / nearest;
    return max(line, crease * CEL_INNER) * (1.0 - smoothstep(CEL_DISTANCE * 0.5, CEL_DISTANCE, d));
}

void main() {
    float depth = texture(depthtex0, uv).x;
    vec3 view = viewPos(uv, depth);
    vec3 c;
    if (depth >= 1.0) {
        vec3 d = worldDir(view);
        c = fullSky(d, true);
        if (isEyeInWater > 0) { vec4 f = worldFog(d * far); c = mix(c, f.rgb, f.a); }
        c *= 1.0 - max(blindness, darknessFactor);
        #if !defined NETHER && !defined END
            // below the horizon at the bottom of the world or in caves there is only darkness
            c *= mix(1.0, 0.15, smoothstep(0.0, -0.4, d.y) * (1.0 - smoothstep(0.0, 0.5, eyeBrightnessSmooth.y / 240.0)));
        #endif
        #ifdef CELSHADING
            // the line belongs to the land in front of the sky, so it disappears in the fog together with it
            float dist, ink = inkWorld(depth, dist);
            if (ink > 0.0) c = inkColor(c, ink * (1.0 - worldFog(toPlayer(view * (dist / -view.z))).a));
        #endif
    } else {
        c = texture(colortex0, uv).rgb;
        #ifdef SSAO
            float ao = 0.0, w = 0.0, mid = viewDistance(depth);
            for (int x = -1; x <= 2; x++) for (int y = -1; y <= 2; y++) {
                vec2 q = uv + (vec2(x, y) - 0.5) * pixel();
                float k = step(abs(viewDistance(textureLod(depthtex0, q, 0.0).x) - mid), 0.1 + mid * 0.03) + 0.001;
                ao += textureLod(colortex6, q, 0.0).x * k; w += k;
            }
            c *= ao / w;
        #endif
        #ifdef CELSHADING
            float dist;
            c = inkColor(c, inkWorld(depth, dist));
        #endif
        if (depth > 0.56) { vec4 f = worldFog(toPlayer(view)); c = mix(c, f.rgb, f.a); }
    }
    outColor = vec4(c, 1.0);
    bool loose = IS_MAT(texture(colortex1, uv).w, MAT_PLANT); // plants and particles
    outCopy = vec4(c, loose ? 10000.0 : 1.0 + min(viewDistance(depth), 5000.0)); // a: distance, for the shore line
}

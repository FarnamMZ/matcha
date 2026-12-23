// composite: outlines for players and NPCs, bending of the picture behind water, sun rays
#include "/lib/common.glsl"
#include "/lib/sky.glsl"
#include "/lib/fog.glsl"
#include "/lib/ink.glsl"
in vec2 uv;
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;

const float SAME = 0.0000005;
// depth without glass and water, with late entities put back in
float solidDepth(vec2 p, inout float entity, inout float text) {
    float d = textureLod(depthtex1, p, 0.0).x;
    vec4 m = textureLod(colortex2, p, 0.0);
    // faint pixels only count if they wrote depth; the round shadows on the ground do not
    bool solid = m.g > 0.6 || m.g > 0.05 && abs(textureLod(depthtex0, p, 0.0).x - m.b) < SAME;
    if (solid && m.b < d - SAME) { entity = 1.0; d = m.b; }
    text = max(text, m.r);
    return d;
}
float inkEntities(out float dist) {
    vec2 s = inkStep();
    vec2 o[4] = vec2[4](vec2(s.x, 0.0), vec2(0.0, s.y), s * 0.75, vec2(s.x, -s.y) * 0.75);
    float entity = 0.0, text = 0.0, line = 0.0, nearest = 0.0;
    float own = solidDepth(uv, entity, text), mid = invZ(own);
    nearest = mid;
    for (int i = 0; i < 4; i++) {
        float a = invZ(solidDepth(uv + o[i], entity, text)), b = invZ(solidDepth(uv - o[i], entity, text));
        nearest = max(nearest, max(a, b));
        float limit = jumpLimit(1.0 / max(mid, max(a, b)));
        line = max(line, smoothstep(limit, limit * 1.6, jump(mid, a, b)));
    }
    dist = 1.0 / max(nearest, 1e-5);
    if (entity < 0.5 || text > 0.05) return 0.0;
    float through = texture(colortex2, uv).a;
    // something else, such as a held item, covers this pixel
    if (through > 0.999 && texture(depthtex0, uv).x < own - SAME) return 0.0;
    return line * saturate(through) * (1.0 - smoothstep(CEL_DISTANCE * 0.5, CEL_DISTANCE, dist));
}

// Glass, ice and slime. A line where the shape ends, bends or changes colour; blocks that belong together share one outline.
float inkGlass(out float dist) {
    dist = far;
    vec2 size = vec2(viewWidth, viewHeight), s = inkStep();
    vec2 o[4] = vec2[4](vec2(s.x, 0.0), vec2(0.0, s.y), s * 0.75, vec2(s.x, -s.y) * 0.75);
    vec4 g = texelFetch(colortex7, ivec2(gl_FragCoord.xy), 0), ga[4], gb[4];
    float any = g.a;
    for (int i = 0; i < 4; i++) {
        ga[i] = texelFetch(colortex7, ivec2(clamp(uv + o[i], pixel(), 1.0 - pixel()) * size), 0);
        gb[i] = texelFetch(colortex7, ivec2(clamp(uv - o[i], pixel(), 1.0 - pixel()) * size), 0);
        any += ga[i].a + gb[i].a;
    }
    if (any == 0.0) return 0.0;
    float own = texelFetch(depthtex0, ivec2(gl_FragCoord.xy), 0).x;
    // the hand, text, or anything else in front of the glass
    if (own < 0.56 || g.a > 0.0 && own < g.a - SAME || texelFetch(colortex2, ivec2(gl_FragCoord.xy), 0).r > 0.05) return 0.0;
    float mid = invZ(own), nearest = mid, line = 0.0;
    for (int i = 0; i < 4; i++) {
        // depth of the glass itself where there is glass, so that things drawn over it get no line
        float a = invZ(ga[i].a > 0.0 ? ga[i].a : textureLod(depthtex0, uv + o[i], 0.0).x), b = invZ(gb[i].a > 0.0 ? gb[i].a : textureLod(depthtex0, uv - o[i], 0.0).x);
        if (g.a > 0.0) { // something else in front of the glass has a line of its own, or, like a grid of a mod, none
            if (ga[i].a == 0.0 && a > mid) a = 2.0 * mid - b;
            else if (gb[i].a == 0.0 && b > mid) b = 2.0 * mid - a;
        }
        // beside the glass only pixels behind it belong to its line
        if (g.a > 0.0 || ga[i].a > 0.0 && a > mid || gb[i].a > 0.0 && b > mid) {
            nearest = max(nearest, max(a, b));
            float limit = jumpLimit(1.0 / max(mid, max(a, b)));
            line = max(line, smoothstep(limit, limit * 1.6, jump(mid, a, b)));
        }
        if (g.a > 0.0 && ga[i].a > 0.0 && gb[i].a > 0.0) {
            line = max(line, smoothstep(0.25, 0.5, 1.0 - dot(unpackNormal(ga[i].xy), unpackNormal(gb[i].xy))) * CEL_INNER);
            line = max(line, step(0.02, abs(ga[i].z - gb[i].z)));
        }
    }
    dist = 1.0 / nearest;
    return line * (1.0 - smoothstep(CEL_DISTANCE * 0.5, CEL_DISTANCE, dist));
}

void main() {
    vec2 p = uv;
    #if WATER_REFRACTION_ON == 1
        vec4 data = texture(colortex1, uv);
        if (IS_MAT(data.w, MAT_WATER) && isEyeInWater == 0) {
            float d0 = texture(depthtex0, uv).x;
            float thick = viewDistance(texture(depthtex1, uv).x) - viewDistance(d0);
            vec3 n = unpackNormal(data.xy);
            vec2 q = uv + (mat3(gbufferModelView) * vec3(n.x, 0.0, n.z)).xy * 0.22 * (WATER_STYLE == 1 ? max(WATER_REFRACTION, 0.6) : WATER_REFRACTION) * saturate(thick) / (1.0 + viewDistance(d0) * 0.12);
            vec4 there = texelFetch(colortex1, ivec2(q * vec2(viewWidth, viewHeight)), 0);
            if (IS_MAT(there.w, MAT_WATER) && abs(there.z - packFilter(vec3(1.0))) > 0.00001) p = q; // never pull in the shore or something in front
        }
    #endif
    vec3 c = texture(colortex0, p).rgb;
    vec4 water = texelFetch(colortex1, ivec2(p * vec2(viewWidth, viewHeight)), 0);
    if (IS_MAT(water.w, MAT_WATER)) {
        vec3 front = texelFetch(colortex8, ivec2(p * vec2(viewWidth, viewHeight)), 0).rgb;
        c = max(c - front, 0.0) * unpackFilter(water.z) + front;
    }
    #ifdef CELSHADING
        float dist;
        float ink = inkEntities(dist);
        if (ink > 0.0) c = inkColor(c, ink * (1.0 - worldFog(worldDir(viewPos(uv, 0.9)) * dist).a));
        #ifdef CEL_GLASS
            ink = inkGlass(dist);
            if (ink > 0.0) c = inkColor(c, ink * (1.0 - worldFog(worldDir(viewPos(uv, 0.9)) * dist).a));
        #endif
    #endif
    #if defined SUN_RAYS && !defined NETHER && !defined END
        vec4 sp = gbufferProjection * vec4(shadowLightPosition, 1.0);
        if (sp.w > 0.0 && isEyeInWater == 0) {
            vec2 s = sp.xy / sp.w * 0.5 + 0.5;
            float ndc = dot(normalize(viewPos(uv, 0.9)), normalize(shadowLightPosition));
            float fade = pow(saturate(ndc), 6.0) * (1.0 - rainStrength);
            if (fade > 0.01) {
                float sum = 0.0;
                float j = screenNoise(gl_FragCoord.xy + float(frameCounter % 8) * (AA == 2 ? 5.588 : 0.0));
                for (int i = 0; i < 14; i++) {
                    vec2 q = mix(uv, s, (float(i) + j) / 14.0 * 0.9);
                    if (q == clamp(q, 0.0, 1.0)) sum += step(1.0, textureLod(depthtex1, q, 0.0).x);
                }
                c += directLight() * sum / 14.0 * fade * 0.28 * RAY_STRENGTH * smoothstep(0.0, 0.4, eyeBrightnessSmooth.y / 240.0);
            }
        }
    #endif
    outColor = vec4(c, 1.0);
}

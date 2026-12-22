// Toon lighting for every surface.
#include "/lib/sky.glsl"

float bands(float x) {
    #if LIGHT_BANDS == 0
        return x;
    #else
        float t = x * float(LIGHT_BANDS), i = min(floor(t), float(LIGHT_BANDS) - 1.0);
        return saturate((i + smoothstep(0.42, 0.58, t - i)) / float(LIGHT_BANDS));
    #endif
}

vec3 distortShadow(vec3 p) { return vec3(p.xy / (length(p.xy) * 0.86 + 0.14), p.z * 0.25); }

float sunShadow(vec3 player, vec3 n, float skyLight) {
    float open = smoothstep(0.80, 0.94, skyLight); // where there is no shadow map: lit under open sky only
    #if defined NETHER || defined END
        return 1.0;
    #elif !defined SHADOWS
        return open;
    #else
        float dist = length(player.xz) / shadowDistance;
        if (dist > 1.0) return open;
        vec3 q = player + n * (0.05 + 0.22 * dist * 2048.0 / float(shadowMapResolution));
        vec3 p = (shadowProjection * (shadowModelView * vec4(q, 1.0))).xyz;
        p = distortShadow(p) * 0.5 + 0.5;
        p.z -= 0.00012;
        float s = 0.0;
        vec2 r = vec2(SHADOW_SOFTNESS / float(shadowMapResolution));
        #if SHADOW_QUALITY == 0
            s = texture(shadowtex0, p);
        #elif SHADOW_QUALITY == 1
            for (int i = 0; i < 4; i++) s += texture(shadowtex0, vec3(p.xy + (vec2(i & 1, i >> 1) * 2.0 - 1.0) * 0.6 * r, p.z)) * 0.25;
        #else
            for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) s += texture(shadowtex0, vec3(p.xy + vec2(x, y) * r, p.z)) / 9.0;
        #endif
        s = smoothstep(0.22, 0.78, s); // firm, drawn-looking edge
        return mix(s, open, smoothstep(0.82, 1.0, dist));
    #endif
}

// n: world normal, lm: x block light, y sky light, plant: 1 = lit the same from all sides
vec3 lightSurface(vec3 player, vec3 n, vec2 lm, float ao, float plant) {
    vec3 L = lightDir();
    float ndl = mix(dot(n, L), 0.80, plant);
    float facing = saturate(ndl * 1.45 + 0.05);
    vec3 sun = directLight();
    float shade = 0.0;
    if (facing > 0.0 && lm.y > 0.02) shade = sunShadow(player, mix(n, vec3(0.0, 1.0, 0.0), plant), lm.y);
    float direct = bands(facing) * shade;
    #if !defined NETHER && !defined END
        #ifdef CAUSTICS
            if (isEyeInWater == 1) {
                vec2 q = (cameraPosition.xz + player.xz) * 0.9 + L.xz * player.y;
                float c = abs(noise2(q + frameTimeCounter * 0.5) - noise2(q * 1.3 - frameTimeCounter * 0.4 + 9.0));
                direct *= 0.7 + 1.3 * (1.0 - smoothstep(0.03, 0.11, c));
            }
        #endif
        direct *= smoothstep(0.0, 0.25, lm.y); // no leaks into caves
    #endif

    float side = 0.86 + 0.14 * n.y - 0.07 * abs(n.x);
    side = mix(side, 0.95, plant);
    #if defined NETHER || defined END
        float sky = 1.0;
    #else
        float sky = lm.y * lm.y * (0.35 + 0.65 * lm.y);
    #endif
    vec3 ambient = ambientLight() * sky * side;

    float torch = lm.x;
    #ifdef HAND_LIGHT
        float held = float(max(heldBlockLightValue, heldBlockLightValue2));
        torch = max(torch, saturate((held - length(player) * 1.1) / 15.0));
    #endif
    #if LIGHT_BANDS > 0 // rings of light around torches
        float rings = float(LIGHT_BANDS) * 2.0, r = torch * rings;
        torch = mix(torch, (floor(r) + smoothstep(0.30, 0.70, fract(r))) / rings, 0.75);
    #endif
    float t = torch * torch * (0.30 + 0.70 * torch * torch);
    vec3 warm = mix(vec3(1.0, 0.80, 0.58), vec3(1.0, 0.56, 0.26), TORCH_WARMTH);
    vec3 blockGlow = mix(warm, vec3(1.0, 0.92, 0.80), t * 0.5) * t * 1.05 * TORCH_STRENGTH;
    blockGlow *= mix(1.0, 0.45, saturate(luma(ambient + sun * direct) * 1.2)) * (0.85 + 0.15 * n.y);

    vec3 base = vec3(0.034, 0.037, 0.046) * CAVE_LIGHT * (0.6 + screenBrightness) * side;
    base += vec3(0.35, 0.38, 0.42) * nightVision;
    base *= 1.0 - darknessLightFactor;
    return (ambient + blockGlow + base) * ao + sun * direct * mix(1.0, ao, 0.4);
}

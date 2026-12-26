// Water, glass, ice and other see-through blocks. Colours leave this program already multiplied by their opacity.
#include "/lib/common.glsl"
#include "/lib/wave.glsl"
#ifdef VSH
    in vec4 mc_Entity;
    in vec4 at_midBlock;
    in vec2 mc_midTexCoord;
    out vec2 uv, lm;
    out vec4 tint;
    out vec3 player, normal, still; // still: place without waves
    flat out float id;
    flat out vec2 middle; // of the texture
    void main() {
        uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
        lm = saturate(((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy - 1.0 / 32.0) * 16.0 / 15.0);
        tint = gl_Color;
        id = mc_Entity.x;
        middle = mc_midTexCoord;
        normal = normalize(mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal));
        player = toPlayer((gl_ModelViewMatrix * gl_Vertex).xyz);
        still = player;
        #ifdef WATER_WAVES
            vec3 w = player + cameraPosition;
            if (id == 10005.0 && fract(w.y + 0.001) > 0.05) {
                player.y += (waterHeight(w.xz) - 0.6) * 0.05 * WATER_WAVE_HEIGHT;
                // mostly downwards: higher than the land beside it, the water would show its open edge
                if (WATER_SWELL > 0.0) player.y += (waterSwell(w.xz).x * 0.5 - 0.5) * WATER_SWELL + 0.07 * min(WATER_SWELL * 5.0, 1.0);
            }
        #endif
        gl_Position = jitter(gl_ProjectionMatrix * (gbufferModelView * vec4(player, 1.0)));
    }
#else
    #include "/lib/light.glsl"
    #include "/lib/fog.glsl"
    in vec2 uv, lm;
    in vec4 tint;
    in vec3 player, normal, still;
    flat in float id;
    flat in vec2 middle;
    /* RENDERTARGETS: 0,1,2,7,8 */
    layout(location = 0) out vec4 outColor;
    layout(location = 1) out vec4 outData;
    layout(location = 2) out vec4 outMask;
    layout(location = 3) out vec4 outGlass;
    layout(location = 4) out vec4 outFront;

    float ripple(vec2 p) {
        float t = frameTimeCounter * WATER_SPEED;
        return noise2(p * 0.9 + vec2(t * 0.55, t * 0.3)) * 0.6 + noise2(p * 2.1 - vec2(t * 0.5, -t * 0.7)) * 0.4;
    }
    // Follows the mirrored ray through the picture. a = 1 when it hit something.
    vec4 traceScene(vec3 origin, vec3 dir) {
        #if WATER_MIRROR < 2
            return vec4(0.0);
        #else
            float len = 0.35, dither = screenNoise(gl_FragCoord.xy + float(frameCounter % 8) * (AA == 2 ? 5.588 : 0.0));
            vec3 p = origin + dir * len * dither;
            for (int i = 0; i < REFLECTION_STEPS; i++) {
                p += dir * len;
                len *= 1.28;
                vec4 c = gbufferProjection * vec4(p, 1.0);
                if (c.w <= 0.0) break;
                vec3 s = c.xyz / c.w * 0.5 + 0.5;
                if (any(lessThan(s.xy, vec2(0.0))) || any(greaterThan(s.xy, vec2(1.0)))) break;
                float d = textureLod(depthtex1, s.xy, 0.0).x;
                if (d < 1.0 && d < s.z) {
                    float behind = -p.z - viewDistance(d);
                    if (behind < len * 1.6 + 0.3 && d > 0.56) {
                        vec3 lo = p - dir * len / 1.28, hi = p; // home in on the surface
                        for (int k = 0; k < 5; k++) {
                            vec3 m = (lo + hi) * 0.5;
                            c = gbufferProjection * vec4(m, 1.0);
                            s = c.xyz / c.w * 0.5 + 0.5;
                            if (textureLod(depthtex1, s.xy, 0.0).x < s.z) hi = m; else lo = m;
                        }
                        vec2 e = smoothstep(vec2(0.0), vec2(WATER_STYLE == 1 ? 0.03 : 0.10, 0.10), s.xy) * smoothstep(vec2(0.0), vec2(WATER_STYLE == 1 ? 0.03 : 0.10, 0.10), 1.0 - s.xy);
                        return vec4(textureLod(colortex4, s.xy, 0.0).rgb, e.x * e.y);
                    }
                }
            }
            return vec4(0.0);
        #endif
    }

    void main() {
        vec4 tex = texture(gtexture, uv);
        vec3 n = gl_FrontFacing ? normal : -normal;
        vec3 dir = normalize(player);
        vec3 light = lightSurface(player, n, lm, 1.0, 0.0);
        vec3 color; float alpha;
        float mat = MAT_NONE;
        vec3 outN = n;
        float filterData = packFilter(vec3(1.0));

        if (id == 10005.0) {
            mat = MAT_WATER;
            vec3 w = player + cameraPosition;
            vec2 q = abs(normal.y) > 0.5 ? w.xz : vec2(w.x + w.z, w.y * 0.7 + frameTimeCounter);
            #ifdef WATER_WAVES
                float h = ripple(q), hx = ripple(q + vec2(0.12, 0.0)), hz = ripple(q + vec2(0.0, 0.12));
                vec2 slope = vec2(h - hx, h - hz) * 1.1 * WATER_WAVE_HEIGHT;
                vec2 roll = waterSwell(w.xz).yz * WATER_SWELL * 0.5;
                #if WATER_STYLE == 1
                    float far0 = length(player), e = 0.10 + far0 * 0.004;
                    h = realWaves(q, far0);
                    slope = vec2(h - realWaves(q + vec2(e, 0.0), far0), h - realWaves(q + vec2(0.0, e), far0)) / e * 0.85 * WATER_WAVE_HEIGHT / (1.0 + far0 * 0.010);
                #endif
                slope -= roll;
                slope *= 1.0 / (1.0 + length(player) * 0.03);
            #else
                float h = 0.5; vec2 slope = vec2(0.0), roll = vec2(0.0);
            #endif
            if (abs(normal.y) > 0.5) outN = normalize(vec3(slope.x, n.y > 0.0 ? 1.0 : -1.0, slope.y));

            float bed = viewDistance(texelFetch(depthtex1, ivec2(gl_FragCoord.xy), 0).x);
            float thick = max(bed - viewDistance(gl_FragCoord.z), 0.0) * length(player) / max(viewDistance(gl_FragCoord.z), 0.05);

            #if WATER_COLOR == 0
                vec3 body = waterColor(tint.rgb);
            #else
                vec3 body = rgb255(WATER_R, WATER_G, WATER_B);
            #endif
            #ifdef WATER_TEXTURE
                body *= 0.55 + 0.9 * luma(toLinear(tex.rgb));
            #endif
            vec3 hue = body / max(max(body.r, body.g), max(body.b, 0.001));
            body *= light * 0.85;
            float tone = 1.0;
            if (abs(normal.y) > 0.5) {
                // the side of a swell that faces the light is brighter, in flat tones
                if (WATER_SWELL > 0.0 && WATER_STYLE == 0) {
                    float lit = dot(-roll, normalize(lightDir().xz + 1e-4)) / WATER_SWELL;
                    tone = 0.78 + 0.22 * smoothstep(-0.075, -0.060, lit) + 0.35 * smoothstep(0.060, 0.075, lit);
                }
            }
            if (isEyeInWater == 1) {
                alpha = 0.35;
                color = body * alpha;
            } else {
                // The water filters the light from the ground: other colours than its own go first. How much is left follows
                // the light of the game, which loses one of its 15 levels per block of water: hardly any change at first,
                // then a quick drop into the dark. This uses the real depth, so shallow water is also clear from the side.
                // Falling and sloped water is a thin sheet, whatever is behind it.
                float level = smoothstep(0.970, 0.995, abs(normalize(cross(dFdx(still), dFdy(still))).y));
                float left = saturate(1.0 - thick * abs(dir.y) * level * WATER_DENSITY_ABOVE * 2.1 / 15.0);
                left /= 4.0 - 3.0 * left;
                left = mix(left, 1.0 - pow(1.0 - left, 4.0), 0.5);
                vec3 sieve = (0.10 + 0.90 * pow(hue * vec3(1.0, 0.45, 1.0), vec3(0.25))) * vec3(0.76, 1.0, 1.0);
                sieve *= 1.00 / luma(sieve); // equally clear in every colour
                vec3 through = min((1.0 - WATER_ALPHA) * sieve, 1.0) * pow(vec3(max(left, 1e-4)), mix(vec3(1.2), vec3(0.9), hue));
                color = body * mix(vec3(0.50), vec3(1.25), hue) * WATER_ALPHA * mix(1.20, 0.50, level);
                alpha = 1.0 - through.g; // red and blue follow in late.glsl
                filterData = packFilter(through);
            }

            color *= tone;
            if (tone > 1.0) color += body * (tone - 1.0) * 0.6;

            float fres = 0.03 + 0.97 * pow(1.0 - saturate(dot(-dir, outN)), 5.0);
            #if WATER_MIRROR > 0
            if (isEyeInWater == 0) {
                vec3 rd = reflect(dir, outN);
                rd.y = abs(rd.y);
                #if WATER_STYLE == 1
                    // waves show us sky from higher up than a flat mirror would, so the far water stays blue
                    vec3 up = normalize(vec3(rd.x, rd.y * 1.7 + 0.10, rd.z));
                    float k = mix(0.14, 0.90, pow(1.0 - saturate(dot(-dir, outN)), 3.6));
                    color *= 0.80;
                #else
                    vec3 up = rd;
                    float k = saturate(fres * 1.1 + 0.05);
                #endif
                k *= REFLECTION_STRENGTH;
                vec3 sky = fullSky(up, false) * smoothstep(0.35, 0.95, lm.y);
                #if defined NETHER || defined END
                    sky = skyGradient(up);
                #endif
                #if WATER_STYLE == 1
                    sky *= mix(vec3(1.0), vec3(0.60, 0.81, 1.0), dayAmount(sunDir().y)); // by day the water swallows red here too
                #endif
                vec4 hit = traceScene((gbufferModelView * vec4(player, 1.0)).xyz, normalize(mat3(gbufferModelView) * rd));
                color = mix(color, mix(sky, hit.rgb, hit.a), k);
                alpha = mix(alpha, 1.0, k);
                #if !defined NETHER && !defined END
                    #if WATER_STYLE == 1
                        // a soft shimmer under the sun and moon, broken up by the waves; never a hard white patch
                        vec3 L = lightDir(), n2 = normalize(vec3(outN.x * 2.2, outN.y, outN.z * 2.2));
                        float core = pow(saturate(dot(rd, L)), 180.0), sparks = pow(saturate(dot(reflect(dir, n2), L)), 500.0);
                        float g = core * 0.45 + sparks * 0.55;
                        color += directLight() * g * (1.0 - hit.a) * smoothstep(0.85, 0.95, lm.y) * 1.5;
                    #else
                        float g = pow(saturate(dot(rd, lightDir())), 180.0);
                        color += directLight() * smoothstep(0.30, 0.45, g) * smoothstep(0.85, 0.95, lm.y) * 1.6;
                    #endif
                #endif
            }
            #endif
            if (WATER_FOAM > 0.0 && isEyeInWater == 0 && n.y > 0.5) {
                float edge = 0.32 * WATER_FOAM * (0.6 + 0.8 * h);
                float foam = smoothstep(edge, edge * 0.75, thick * abs(dir.y));
                color = mix(color, light * 0.85, foam * 0.85); alpha = mix(alpha, 1.0, foam * 0.85);
            }
        } else {
            bool glass = id == 10008.0, ice = id == 10009.0;
            #ifdef GLASS_JOINED
                // one even colour from the middle of the texture, so blocks next to each other melt together
                if (glass || ice) {
                    tex = textureLod(gtexture, middle, glass ? 0.0 : 2.0);
                    if (tex.a < 0.10) tex = vec4(0.85, 0.95, 1.0, 0.10); // clear glass
                }
            #endif
            #ifdef CLEAR_ICE
                if (ice) tex = vec4(mix(tex.rgb, vec3(0.62, 0.82, 1.0), 0.4), min(tex.a, 0.38));
            #endif
            vec4 c = tex * vec4(tint.rgb, 1.0);
            alpha = c.a;
            if (alpha < 0.004) discard;
            color = toLinear(c.rgb) * light * alpha;
            #ifdef GLASS_SHINE
                if ((glass || ice) && isEyeInWater == 0) {
                    float f = pow(1.0 - saturate(dot(-dir, n)), 3.0) * 0.55;
                    vec3 rd = reflect(dir, n);
                    color += skyGradient(rd) * f * lm.y * lm.y;
                    alpha = mix(alpha, 1.0, f * 0.6);
                }
            #endif
        }
        vec4 f = worldFog(player);
        color = mix(color, f.rgb * alpha, f.a);
        if (mat == MAT_WATER) color /= unpackFilter(filterData); // only the light from behind may be filtered
        outColor = vec4(color, alpha);
        outData = mat == MAT_WATER ? vec4(packNormal(outN), filterData, mat)
                : alpha > 0.7 ? vec4(packNormal(vec3(0.0, 1.0, 0.0)), filterData, MAT_WATER) // the solid parts of glass: no filter
                : vec4(0.0); // clear glass keeps what is stored
        bool outlined = id == 10008.0 || id == 10009.0 || id == 10010.0;
        outGlass = outlined ? vec4(packNormal(n), dot(textureLod(gtexture, middle, id == 10008.0 ? 0.0 : 2.0).rgb, vec3(0.21, 0.47, 0.32)), gl_FragCoord.z) : vec4(0.0);
        outFront = mat == MAT_WATER ? vec4(0.0, 0.0, 0.0, 1.0) : outColor; // water starts it anew
        outMask = vec4(0.0, 0.0, 0.0, alpha); // only fades colortex2.a, see shaders.properties
    }
#endif

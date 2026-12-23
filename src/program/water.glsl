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
    // Thin drawn curves that wander over the surface and break off here and there.
    float drawnLines(vec2 p) {
        float t = frameTimeCounter * WATER_SPEED;
        vec2 q = p * vec2(0.30, 0.46) + vec2(noise2(p * 0.42 + t * 0.22), noise2(p * 0.42 + 31.0 - t * 0.18)) * 1.4;
        float n = noise2(q + vec2(t * 0.16, -t * 0.10));
        float d = abs(n - 0.5) / max(length(vec2(dFdx(n), dFdy(n))), 1e-4);      // distance from the curve in pixels
        float wide = clamp(0.045 * viewHeight / max(length(player), 0.5), 0.8, 7.0); // about as thick as a pixel of a block
        float broken = smoothstep(0.52, 0.60, noise2(p * 0.24 + vec2(-t * 0.12, t * 0.15) + 17.0));
        return (1.0 - smoothstep(wide * 0.5, wide * 0.5 + 1.0, d)) * broken * (1.0 - smoothstep(35.0, 70.0, length(player)));
    }
    // Is there land at this place just under the surface? Looks at the finished solid world.
    float landAt(vec3 at) {
        vec4 c = gbufferProjection * (gbufferModelView * vec4(at, 1.0));
        vec3 s = c.xyz / c.w * 0.5 + 0.5;
        if (c.w <= 0.0 || s != clamp(s, 0.0, 1.0)) return 0.0;
        float front = c.w - texelFetch(colortex4, ivec2(s.xy * vec2(viewWidth, viewHeight)), 0).a + 1.0;
        return step(0.01 + c.w * 0.002, front) * step(front, 2.5); // much nearer things only stand in the way
    }
    // Lines that follow the shore at a slowly changing distance.
    float shoreLines(vec3 at) {
        float t = frameTimeCounter * WATER_SPEED * 1.6;
        vec2 w = at.xz + cameraPosition.xz;
        float sway = 0.5 + 0.5 * sin(t + noise2(w * 0.35) * 5.0);
        float r = 0.14 + 0.20 * sway, near = 0.0, beyond = 0.0;
        vec2 edge = gl_FragCoord.xy * pixel(); // land outside the picture is unknown
        edge = smoothstep(0.02, 0.16, min(edge, 1.0 - edge));
        vec2 o[8] = vec2[8](vec2(1, 0), vec2(-1, 0), vec2(0, 1), vec2(0, -1), vec2(0.7071), vec2(-0.7071), vec2(0.7071, -0.7071), vec2(-0.7071, 0.7071));
        for (int i = 0; i < 8; i++) {
            vec3 d = vec3(o[i].x, 0.0, o[i].y);
            near = max(near, landAt(at + d * r - vec3(0.0, 0.08, 0.0)));
            beyond = max(beyond, landAt(at + d * (r + 0.075) - vec3(0.0, 0.08, 0.0)));
        }
        return beyond * (1.0 - near) * edge.x * edge.y * (1.0 - smoothstep(30.0, 60.0, length(player)));
    }
    // Follows the mirrored ray through the picture. a = 1 when it hit something.
    vec4 traceScene(vec3 origin, vec3 dir) {
        #if WATER_REFLECTION < 2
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
                        vec2 e = smoothstep(0.0, 0.10, s.xy) * smoothstep(0.0, 0.10, 1.0 - s.xy);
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
                slope -= roll;
                slope *= 1.0 / (1.0 + length(player) * 0.03);
            #else
                float h = 0.5; vec2 slope = vec2(0.0), roll = vec2(0.0);
            #endif
            if (abs(normal.y) > 0.5) outN = normalize(vec3(slope.x, n.y > 0.0 ? 1.0 : -1.0, slope.y));

            float bed = viewDistance(texelFetch(depthtex1, ivec2(gl_FragCoord.xy), 0).x);
            float thick = max(bed - viewDistance(gl_FragCoord.z), 0.0) * length(player) / max(viewDistance(gl_FragCoord.z), 0.05);

            #if WATER_COLOR == 0
                vec3 body = toLinear(tint.rgb);
            #else
                vec3 body = rgb255(WATER_R, WATER_G, WATER_B);
            #endif
            #ifdef WATER_TEXTURE
                body *= 0.55 + 0.9 * luma(toLinear(tex.rgb));
            #endif
            vec3 hue = body / max(max(body.r, body.g), max(body.b, 0.001));
            body *= light * 0.85;
            float drawn = 0.0, tone = 1.0;
            if (abs(normal.y) > 0.5) {
                // the side of a swell that faces the light is brighter, in flat tones
                if (WATER_SWELL > 0.0) {
                    float lit = dot(-roll, normalize(lightDir().xz + 1e-4)) / WATER_SWELL;
                    tone = 0.78 + 0.22 * smoothstep(-0.075, -0.060, lit) + 0.35 * smoothstep(0.060, 0.075, lit);
                }
                #ifdef WATER_LINES
                    drawn = drawnLines(w.xz) * 0.55;
                #endif
                #ifdef SHORE_LINE
                    if (isEyeInWater == 0) drawn = max(drawn, shoreLines(player) * 0.80);
                #endif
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
                float left = saturate(1.0 - thick * abs(dir.y) * level * WATER_DENSITY_ABOVE * 4.0 / 15.0);
                left /= 4.0 - 3.0 * left;
                left = mix(left, 1.0 - pow(1.0 - left, 4.0), 0.5);
                vec3 through = min((1.0 - WATER_ALPHA) * mix(vec3(0.50), vec3(1.80), pow(hue, vec3(0.8))), 1.0) * pow(vec3(max(left, 1e-4)), mix(vec3(1.2), vec3(0.9), hue));
                color = body * mix(vec3(0.50), vec3(1.25), hue) * WATER_ALPHA * mix(1.20, 0.50, level);
                alpha = 1.0 - through.g; // red and blue follow in late.glsl
                filterData = packFilter(through);
            }

            color *= tone;
            if (tone > 1.0) color += body * (tone - 1.0) * 0.6;
            color = mix(color, light * mix(vec3(0.42), vec3(0.72), hue), drawn); alpha = mix(alpha, 1.0, drawn); // light lines, tinted by the water

            float fres = 0.03 + 0.97 * pow(1.0 - saturate(dot(-dir, outN)), 5.0);
            #if WATER_REFLECTION > 0
            if (isEyeInWater == 0) {
                vec3 rd = reflect(dir, outN);
                rd.y = abs(rd.y);
                vec3 sky = fullSky(rd, false) * smoothstep(0.35, 0.95, lm.y);
                #if defined NETHER || defined END
                    sky = skyGradient(rd);
                #endif
                vec4 hit = traceScene((gbufferModelView * vec4(player, 1.0)).xyz, normalize(mat3(gbufferModelView) * rd));
                float k = saturate(fres * 1.1 + 0.05) * REFLECTION_STRENGTH;
                color = mix(color, mix(sky, hit.rgb, hit.a), k);
                alpha = mix(alpha, 1.0, k);
                // sun glints
                #if !defined NETHER && !defined END
                    float g = pow(saturate(dot(rd, lightDir())), 180.0);
                    color += directLight() * smoothstep(0.30, 0.45, g) * smoothstep(0.85, 0.95, lm.y) * 1.6;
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

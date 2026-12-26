// Blocks, entities, particles and the hand. One program, small differences behind TERRAIN / ENTITY / HAND / PARTICLE.
#include "/lib/common.glsl"
#ifdef VSH
    #include "/lib/wave.glsl"
    in vec4 mc_Entity;
    in vec4 at_midBlock;
    #ifdef ENTITY
        // See-through name tags have no light or normal, and Iris 1.11 looks for their colour in the wrong slot.
        layout(location = 2) in vec4 slotTwo;
    #endif
    out vec2 uv, lm;
    out vec4 tint;
    out vec3 player, normal;
    flat out float id, glow, plainText;
    void main() {
        uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
        lm = saturate(((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy - 1.0 / 32.0) * 16.0 / 15.0);
        tint = gl_Color;
        id = 0.0; glow = 0.0; plainText = 0.0;
        vec3 n = gl_NormalMatrix * gl_Normal;
        normal = dot(n, n) < 0.0001 ? vec3(0.0, 1.0, 0.0) : normalize(mat3(gbufferModelViewInverse) * n);
        player = toPlayer((gl_ModelViewMatrix * gl_Vertex).xyz);
        #ifdef ENTITY
            if (dot(gl_Normal, gl_Normal) < 0.01) { plainText = 1.0; tint = slotTwo; }
        #endif
        #ifdef TERRAIN
            id = mc_Entity.x;
            glow = at_midBlock.w / 15.0;
            player = wavePosition(player, id, at_midBlock.xyz / 64.0, lm.y);
            gl_Position = jitter(gl_ProjectionMatrix * (gbufferModelView * vec4(player, 1.0)));
        #else
            gl_Position = jitter(ftransform());
        #endif
    }
#else
    #include "/lib/light.glsl"
    #include "/lib/fog.glsl"
    #ifdef TERRAIN
        #include "/lib/wave.glsl"
        #include "/lib/lava.glsl"
    #endif
    in vec2 uv, lm;
    in vec4 tint;
    in vec3 player, normal;
    flat in float id, glow, plainText;
    /* RENDERTARGETS: 0,1,2 */
    layout(location = 0) out vec4 outColor;
    layout(location = 1) out vec4 outData;
    layout(location = 2) out vec4 outMask;
    void main() {
        vec4 tex = texture(gtexture, uv);
        #ifdef ENTITY
            vec2 w = fwidth(uv); // must stay above discard: after it, pixels on the edge of a mob can wrongly get 0 here
        #endif
        #ifdef TERRAIN
            vec4 color = vec4(tex.rgb * tint.rgb, tex.a);
            float ao = mix(1.0, tint.a, VANILLA_AO);
        #else
            vec4 color = tex * tint;
            float ao = 1.0;
        #endif
        if (color.a < alphaTestRef) discard;
        vec3 n = gl_FrontFacing ? normal : -normal;
        float plant = float(id > 10000.5 && id < 10003.5 || id == 10005.0);
        #ifdef PARTICLE
            plant = 1.0; n = vec3(0.0, 1.0, 0.0);
        #endif
        bool late = texelFetch(colortex4, ivec2(gl_FragCoord.xy), 0).a > 0.5; // drawn after the solid world was finished
        bool isText = false, fullBright = false;
        #ifdef ENTITY
            bool seeThrough = plainText > 0.5 || w.x + w.y == 0.0;
            isText = entityId == 10500 || seeThrough;
            fullBright = seeThrough || isText && (tint.a < 0.9 || gl_FragCoord.z > texelFetch(depthtex1, ivec2(gl_FragCoord.xy), 0).x);
            color.rgb = mix(color.rgb, entityColor.rgb, entityColor.a);
        #endif
        vec3 albedo = toLinear(color.rgb);
        #ifdef WHITE_WORLD
            #ifdef TERRAIN
                albedo = vec3(0.80);
            #endif
        #endif
        vec3 light = vec3(1.0);
        if (!fullBright) {
            light = lightSurface(player, n, lm, ao, isText ? 1.0 : plant);
            if (id == 10006.0) light = max(light, vec3(1.25));                         // lava
            else if (glow > 0.0) light = max(light, vec3(mix(0.7, 2.1, smoothstep(0.25, 0.9, luma(albedo))) * GLOW_STRENGTH * sqrt(glow)));
            #ifdef ENTITY
                if (isText) light = max(light, vec3(0.30));
            #endif
        }
        outColor = vec4(albedo * light, color.a);
        #if defined TERRAIN && LAVA_STYLE == 1 && !defined WHITE_WORLD
            if (id == 10006.0) {
                vec3 slope = normalize(cross(dFdx(player), dFdy(player)));
                outColor.rgb = lavaColor(player + cameraPosition, n, dot(slope, n) < 0.0 ? -slope : slope, length(player));
            }
        #endif
        #ifndef HAND
            if (late && !fullBright) { vec4 f = worldFog(player); outColor.rgb = mix(outColor.rgb, f.rgb, f.a); }
        #endif

        #ifdef HAND
            float mat = MAT_HAND;
        #else
            float mat = isText ? MAT_TEXT : plant > 0.5 ? MAT_PLANT : MAT_SOLID;
        #endif
        outData = vec4(packNormal(plant > 0.5 ? vec3(0.0, 1.0, 0.0) : n), lm.y, mat);
        outMask = vec4(0.0, 0.0, 0.0, 1.0);
        #ifdef ENTITY
            if (isText) outMask = vec4(1.0, 0.0, 0.0, 1.0);
            else if (color.a > 0.1) outMask = vec4(0.0, color.a, gl_FragCoord.z, 1.0);
        #endif
    }
#endif

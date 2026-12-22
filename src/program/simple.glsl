// Things without lighting: glints, eyes, beams, rain, lines, cracks.
#include "/lib/common.glsl"
#ifdef VSH
    out vec2 uv, lm;
    out vec4 tint;
    void main() {
        uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
        lm = saturate(((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy - 1.0 / 32.0) * 16.0 / 15.0);
        tint = gl_Color;
        gl_Position = jitter(ftransform());
    }
#else
    #ifdef WEATHER
        #include "/lib/sky.glsl"
    #endif
    in vec2 uv, lm;
    in vec4 tint;
    /* RENDERTARGETS: 0 */
    layout(location = 0) out vec4 outColor;
    void main() {
        #ifdef UNTEXTURED
            vec4 c = tint;
        #else
            vec4 c = texture(gtexture, uv) * tint;
        #endif
        #ifdef CRACKS
            if (c.a < 0.1) discard;
            outColor = c; // multiplied onto the block by the game
            return;
        #endif
        #ifdef SELECTION
            #ifdef CUSTOM_BOX
                if (renderStage == MC_RENDER_STAGE_OUTLINE) c = vec4(BOX_R / 255.0, BOX_G / 255.0, BOX_B / 255.0, 1.0);
            #endif
        #endif
        if (c.a < 0.004) discard;
        outColor = vec4(toLinear(c.rgb), c.a);
        #ifdef WEATHER
            outColor.rgb = c.rgb * (ambientLight() * lm.y + 0.03 + lm.x * lm.x * vec3(0.5, 0.35, 0.2)) * 1.3;
        #endif
        #ifdef BEAM
            outColor.rgb *= 1.8;
        #endif
        #ifdef EYES
            outColor.rgb *= 1.6;
        #endif
    }
#endif

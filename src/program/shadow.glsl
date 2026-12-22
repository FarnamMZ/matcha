#include "/lib/common.glsl"
#ifdef VSH
    #include "/lib/wave.glsl"
    uniform mat4 shadowModelViewInverse;
    in vec4 mc_Entity;
    in vec4 at_midBlock;
    in vec2 mc_midTexCoord;
    out vec2 uv;
    out float alpha;
    void main() {
        uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
        alpha = gl_Color.a;
        vec4 view = gl_ModelViewMatrix * gl_Vertex;
        #ifdef WAVING_SHADOWS
            if (mc_Entity.x > 10000.0) {
                float sky = saturate((gl_TextureMatrix[1] * gl_MultiTexCoord1).y);
                vec3 p = (shadowModelViewInverse * view).xyz;
                view = shadowModelView * vec4(wavePosition(p, mc_Entity.x, at_midBlock.xyz / 64.0, uv.y < mc_midTexCoord.y, sky), 1.0);
            }
        #endif
        vec4 clip = gl_ProjectionMatrix * view;
        clip.xy /= length(clip.xy) * 0.86 + 0.14; // same squeeze as lib/light.glsl: more detail near the player
        clip.z *= 0.25;
        gl_Position = clip;
        if (mc_Entity.x == 10005.0) gl_Position = vec4(-2.0, -2.0, -2.0, 1.0);
    }
#else
    in vec2 uv;
    in float alpha;
    layout(location = 0) out vec4 outColor;
    void main() {
        vec4 c = texture(gtexture, uv);
        if (c.a * max(alpha, 0.5) < 0.2) discard;
        outColor = c;
    }
#endif

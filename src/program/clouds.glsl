// The game's own blocky clouds.
#include "/lib/common.glsl"
#ifdef VSH
    out vec4 tint;
    out vec3 player;
    void main() {
        tint = gl_Color;
        player = toPlayer((gl_ModelViewMatrix * gl_Vertex).xyz);
        gl_Position = jitter(ftransform());
    }
#else
    #include "/lib/sky.glsl"
    in vec4 tint;
    in vec3 player;
    /* RENDERTARGETS: 0 */
    layout(location = 0) out vec4 outColor;
    void main() {
        vec3 c = cloudColor(smoothstep(0.75, 0.95, luma(tint.rgb) / max(max(skyColor.b, luma(tint.rgb)), 0.05)));
        vec3 d = normalize(player);
        // soft and see-through: the sky colours them, less so straight above
        c = mix(c, skyGradient(d), 0.50 - 0.15 * abs(d.y));
        float a = tint.a * CLOUD_ALPHA * 0.75;
        c = mix(c, skyGradient(d), smoothstep(0.35, 1.0, length(player.xz) / 1200.0));
        outColor = vec4(c, a);
    }
#endif

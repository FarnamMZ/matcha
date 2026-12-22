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
    /* RENDERTARGETS: 0,1 */
    layout(location = 0) out vec4 outColor;
    layout(location = 1) out vec4 outData;
    void main() {
        vec3 c = cloudColor(smoothstep(0.75, 0.95, luma(tint.rgb) / max(max(skyColor.b, luma(tint.rgb)), 0.05)));
        vec3 d = normalize(player);
        // soft and see-through: the sky colours them, less so straight above
        c = mix(c, skyGradient(d), 0.50 - 0.15 * abs(d.y));
        float a = tint.a * CLOUD_ALPHA * 0.75;
        c = mix(c, skyGradient(d), smoothstep(0.35, 1.0, length(player.xz) / 1200.0));
        // at night the clouds are nearly black: cover the stars behind them without getting brighter
        float solid = mix(max(a, tint.a * CLOUD_ALPHA), a, dayAmount(sunDir().y));
        c = mix(skyGradient(d), c, a / max(solid, 0.001));
        outColor = vec4(c, solid);
        outData = vec4(0.0); // so that water below does not colour the cloud
    }
#endif

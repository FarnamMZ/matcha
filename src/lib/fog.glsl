// Fog for one surface. Returns the colour in rgb and how much of it covers the surface in a.
vec3 waterBody() {
    float light = max(max(eyeBrightnessSmooth.y, eyeBrightnessSmooth.x * 0.5) / 240.0, 0.12);
    vec3 c = rgb255(WATER_R, WATER_G, WATER_B);
    #if WATER_COLOR == 0
        // the game only tells the colour of its underwater fog here: strongly blue, or a dull brown green in swamps
        float murky = 1.0 - smoothstep(1.1, 2.0, fogColor.b / max(max(fogColor.r, fogColor.g), 0.002));
        c = mix(c, waterColor(vec3(0.38, 0.48, 0.39)), murky);
    #endif
    return c * light * (luma(ambientLight()) * 1.9 + 0.02);
}
vec4 worldFog(vec3 player) {
    float dist = length(player);
    vec3 dir = player / max(dist, 1e-3);
    vec3 color = vec3(0.0);
    float amount = 0.0;
    if (isEyeInWater == 1) {
        color = waterBody();
        amount = 1.0 - exp(-dist * 0.035 * WATER_DENSITY);
    } else if (isEyeInWater == 2) {
        color = vec3(1.3, 0.28, 0.02);
        amount = 1.0 - exp(-dist * 1.6);
    } else if (isEyeInWater == 3) {
        color = vec3(0.55, 0.68, 0.85) * max(eyeBrightnessSmooth.y / 240.0, 0.1);
        amount = 1.0 - exp(-dist * 1.4);
    } else {
        #if defined NETHER
            #ifdef NETHER_FOG
                color = skyGradient(dir);
                amount = (1.0 - exp(-pow(dist / far * 1.7 * NFOG_STRENGTH, 1.5))) * NFOG_A;
            #endif
        #elif defined END
            #ifdef END_FOG
                color = skyGradient(dir);
                amount = (1.0 - exp(-pow(dist / far * 1.3 * EFOG_STRENGTH, 2.0))) * EFOG_A;
            #endif
        #else
            #ifdef WORLD_FOG
                #ifdef CUSTOM_FOG
                    color = rgb255(FOG_R, FOG_G, FOG_B) * (luma(ambientLight()) * 2.2 + 0.01);
                #else
                    color = skyGradient(normalize(vec3(dir.x, max(dir.y, 0.03), dir.z)));
                #endif
                // underground there is no sky to see, so the fog must not glow
                color *= mix(0.06, 1.0, smoothstep(0.0, 0.5, eyeBrightnessSmooth.y / 240.0));
                float strength = FOG_STRENGTH * (1.0 + rainStrength * 1.5);
                amount = 1.0 - exp(-pow(dist / far * 0.95, 4.0) * strength);
                #ifdef HEIGHT_FOG
                    float low = exp(-max(cameraPosition.y + player.y * 0.5 - 62.0, 0.0) * 0.045);
                    amount = 1.0 - (1.0 - amount) * exp(-dist * 0.0009 * low * strength * eyeBrightnessSmooth.y / 240.0);
                #endif
            #endif
        #endif
        amount = max(amount, smoothstep(0.86, 1.0, length(player.xz) / far)); // hide the edge of the loaded world
    }
    float dark = max(blindness, darknessFactor * 0.7);
    float blind = dark * (1.0 - exp(-dist * 0.45));
    return vec4(color * (1.0 - blind), max(amount, blind));
}

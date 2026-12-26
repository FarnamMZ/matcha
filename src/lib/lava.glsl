// Drawn lava: a slowly turning melt in flat tones, with darker crust drifting on it. Needs wave.glsl.
float lavaHeat(vec2 q, float t, float dist) {
    q *= 1.25;
    // the melt pushes itself around: places are looked up a bit beside where they are, and that bit changes over time
    vec2 bend = vec2(smoothNoise(q * 0.31 + vec2(t * 0.050, -t * 0.031)), smoothNoise(q * 0.31 + vec2(-t * 0.043, t * 0.037) + 31.0)) - 0.5;
    vec2 p = q + bend * 4.2;
    float h = smoothNoise(p * 0.36 + vec2(t * 0.045, t * 0.027)) * 0.60;
    h += mix(0.5, smoothNoise(p * vec2(0.88, 0.80) - vec2(t * 0.061, t * 0.083) + 11.0), 1.0 - 0.7 * smoothstep(30.0, 110.0, dist)) * 0.28;
    float fine = 1.0 - smoothstep(24.0, 70.0, dist); // small shapes would only flicker far away
    h += mix(0.5, smoothNoise(p * 2.1 + vec2(t * 0.12, -t * 0.10) + 57.0), fine) * 0.12;
    return h;
}
// place: position in the world, n: normal of the block side, slope: normal of the real surface
vec3 lavaColor(vec3 place, vec3 n, vec3 slope, float dist) {
    float t = frameTimeCounter * LAVA_SPEED, h;
    if (abs(slope.y) < 0.35) {
        // falling: long drops that run down
        vec2 q = vec2(dot(place.xz, normalize(vec2(-slope.z, slope.x) + 1e-5)) * 1.35, place.y * 0.42 + t * 0.55);
        h = lavaHeat(q, t, dist) + 0.07;
    } else {
        h = lavaHeat(place.xz, t, dist);
        float steep = length(slope.xz);
        if (steep > 0.04) {
            // running over the ground: two copies slide downhill and take turns, so that neither is ever stretched far
            vec2 way = slope.xz / steep * 1.6;
            vec2 turn = fract(t * 0.30 + vec2(0.0, 0.5));
            float a = lavaHeat(place.xz - way * turn.x, t, dist), b = lavaHeat(place.xz - way * turn.y + 5.3, t, dist);
            h = mix(h, mix(a, b, abs(turn.x * 2.0 - 1.0)) + 0.04, smoothstep(0.04, 0.12, steep));
        }
    }
    // calmer far away, where all the shapes together would look like noise
    h = saturate((h - 0.5) * mix(1.9, 1.05, smoothstep(20.0, 110.0, dist)) + 0.5 - (LAVA_CRUST - 0.5) * 0.45);
    // flat tones from cold to hot; the edges are as wide as a pixel, so they stay clean at any distance
    float w = clamp(fwidth(h) * 0.8, 0.008, 0.25);
    // the crust is broken into plates, some still warmer than others
    float plates = smoothNoise(place.xz * 1.5 + place.y * 0.6 + vec2(h * 5.0, t * 0.05)), wp = clamp(fwidth(plates) * 0.8, 0.01, 0.25);
    vec3 c = mix(vec3(0.030, 0.012, 0.012), vec3(0.090, 0.015, 0.008), smoothstep(0.5 - wp, 0.5 + wp, plates));
    c = mix(c, vec3(0.330, 0.035, 0.008), smoothstep(0.24 - w, 0.24 + w, h));
    c = mix(c, vec3(0.950, 0.150, 0.010), smoothstep(0.33 - w, 0.33 + w, h));
    c = mix(c, vec3(1.450, 0.380, 0.022), smoothstep(0.47 - w, 0.47 + w, h));
    c = mix(c, vec3(1.900, 0.800, 0.070), smoothstep(0.70 - w, 0.70 + w, h));
    return c * LAVA_GLOW;
}

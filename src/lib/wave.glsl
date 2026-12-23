// Wind for plants, leaves and water.
vec3 windOffset(vec3 w) {
    float t = frameTimeCounter * 2.6 * WAVE_SPEED;
    float gust = 0.55 + 0.45 * sin(t * 0.31 + w.x * 0.07 + w.z * 0.05);
    float x = sin(t + w.x * 0.9 + w.z * 0.5) + 0.4 * sin(t * 2.3 + w.z * 1.7);
    float z = sin(t * 0.8 + w.z * 0.8 - w.x * 0.4) + 0.3 * sin(t * 1.9 + w.x * 1.3);
    return vec3(x, 0.0, z) * gust * 0.125 * WAVE_AMOUNT;
}
// id: block.properties number, mid: offset from this corner to the middle of the block in blocks
vec3 wavePosition(vec3 player, float id, vec3 mid, float skyLight) {
    vec3 w = player + cameraPosition;
    float calm = 0.15 + 0.85 * smoothstep(0.2, 0.9, skyLight);
    float height = clamp(0.5 - mid.y, 0.0, 1.0); // 0 at the foot of the block: plants bend and stay on the ground, whatever their model
    #ifdef WAVING_PLANTS
        if (id == 10001.0) return player + windOffset(w) * calm * height;
        if (id == 10002.0) return player + windOffset(w) * calm * height * 0.7;
        if (id == 10003.0) return player + windOffset(w) * calm * (0.7 + 0.8 * height);
        if (id == 10007.0) return player + windOffset(w) * calm * 0.35;
    #endif
    #ifdef WAVING_LEAVES
        if (id == 10004.0) { vec3 o = windOffset(w); return player + vec3(o.x, 0.4 * (o.x - o.z), o.z) * 0.55 * calm; }
    #endif
    return player;
}
float waterHeight(vec2 p) {
    float t = frameTimeCounter * 2.2 * WATER_SPEED;
    return sin(p.x * 0.8 + p.y * 0.45 + t) * 0.5 + sin(p.y * 1.15 - p.x * 0.3 + t * 1.3) * 0.5;
}
// Surface of realistic water: four layers of waves, stretched across the wind, each smaller and faster than the one before.
float smoothNoise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0); // rounder than noise2, so that mirrored light has no kinks
    return mix(mix(hash12(i), hash12(i + vec2(1, 0)), f.x), mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), f.x), f.y);
}
float realWaves(vec2 p, float dist) {
    float t = frameTimeCounter * WATER_SPEED;
    mat2 a = mat2(0.80, 0.60, -0.60, 0.80), b = mat2(0.96, -0.28, 0.28, 0.96);
    float h = smoothNoise(a * p * vec2(0.11, 0.30) + vec2(t * 0.10, t * 0.42)) * 1.00;
    h += smoothNoise(b * p * vec2(0.27, 0.70) + vec2(-t * 0.18, t * 0.70) + 7.0) * 0.42;
    // small ones would only flicker far away
    h += smoothNoise(a * p * vec2(0.80, 1.75) + vec2(t * 0.35, -t * 1.05) + 19.0) * 0.13 * (1.0 - smoothstep(20.0, 80.0, dist));
    h += smoothNoise(b * p * vec2(2.30, 4.40) + vec2(t * 0.6, t * 1.9) + 43.0) * 0.030 * (1.0 - smoothstep(6.0, 28.0, dist));
    return h;
}
// Long rolling waves. x: height from -1 to 1, yz: slope of that height along x and z.
vec3 waterSwell(vec2 p) {
    float t = frameTimeCounter * 1.8 * WATER_SPEED;
    vec2 a = vec2(0.40, 0.22), b = vec2(-0.26, 0.58), c = vec2(0.95, -0.52);
    vec3 k = vec3(dot(p, a) + t, dot(p, b) + t * 1.25 + 1.7, dot(p, c) + t * 1.9 + 4.1);
    vec3 w = vec3(0.50, 0.32, 0.18), s = sin(k) * w, d = cos(k) * w;
    return vec3(s.x + s.y + s.z, a * d.x + b * d.y + c * d.z);
}

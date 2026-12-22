// Sun, moon, sky colours, stars and clouds. Also used for reflections and for the colour of distant fog.
vec3 sunDir()   { return worldDir(sunPosition); }
vec3 lightDir() {
    #if defined NETHER || defined END
        return normalize(vec3(0.35, 0.85, 0.25));
    #else
        return worldDir(shadowLightPosition);
    #endif
}
float dayAmount(float sunY) { return smoothstep(-0.08, 0.22, sunY); }
float duskAmount(float sunY) { return smoothstep(-0.22, 0.02, sunY) * (1.0 - smoothstep(0.06, 0.42, sunY)); }

vec3 directLight() {
    #if defined NETHER
        return vec3(0.0);
    #elif defined END
        return vec3(0.42, 0.34, 0.56) * SUN_STRENGTH;
    #else
        float y = sunDir().y;
        vec3 sun = mix(vec3(1.0, 0.46, 0.18), vec3(1.0, 0.93, 0.80), smoothstep(0.02, 0.40, y)) * 0.44;
        vec3 moon = vec3(0.42, 0.50, 0.78) * 0.040 * NIGHT_BRIGHTNESS;
        vec3 c = y > 0.0 ? sun * smoothstep(0.0, 0.07, y) : moon * smoothstep(0.0, 0.10, -y);
        return c * SUN_STRENGTH * (1.0 - 0.85 * rainStrength);
    #endif
}
vec3 ambientLight() {
    #if defined NETHER
        return (vec3(0.46, 0.34, 0.30) + toLinear(fogColor) * 0.35) * AMBIENT_STRENGTH;
    #elif defined END
        return vec3(0.27, 0.24, 0.36) * AMBIENT_STRENGTH;
    #else
        float y = sunDir().y;
        vec3 c = mix(vec3(0.017, 0.021, 0.038) * NIGHT_BRIGHTNESS, vec3(0.56, 0.54, 0.53), dayAmount(y));
        c = mix(c, vec3(0.34, 0.25, 0.29), duskAmount(y) * 0.6);
        c = mix(c, vec3(luma(c)), rainStrength * 0.6);
        return c * AMBIENT_STRENGTH;
    #endif
}

vec3 endSky(vec3 d) {
    float swirl = fbm(d.xz * 2.5 / (abs(d.y) + 0.45) + 3.0);
    vec3 c = mix(vec3(0.020, 0.010, 0.050), vec3(0.16, 0.05, 0.30), swirl * swirl);
    return c + vec3(0.25, 0.08, 0.35) * pow(swirl, 6.0);
}

// Smooth part of the sky, without sun, stars or clouds.
vec3 skyGradient(vec3 d) {
    #if defined NETHER
        return rgb255(NFOG_R, NFOG_G, NFOG_B) * 0.35 + toLinear(fogColor) * 0.65;
    #elif defined END
        return mix(rgb255(EFOG_R, EFOG_G, EFOG_B) * 0.35, endSky(d), smoothstep(-0.1, 0.5, abs(d.y)));
    #else
        vec3 s = sunDir();
        float day = dayAmount(s.y), dusk = duskAmount(s.y);
        float up = max(d.y, 0.0);
        #ifdef CUSTOM_SKY
            vec3 zenith = rgb255(SKY_R, SKY_G, SKY_B);
        #else
            vec3 zenith = mix(vec3(0.12, 0.29, 0.78), toLinear(skyColor), 0.70 * day); // follow the biome a little
        #endif
        vec3 horizon = mix(zenith, vec3(0.50, 0.68, 1.0), 0.70);
        vec3 c = mix(horizon, zenith, 1.0 - pow(1.0 - min(up * 1.35, 1.0), 2.2));
        vec3 night = mix(vec3(0.0016, 0.0030, 0.0056), vec3(0.0002, 0.0004, 0.0010), pow(up, 0.55)) * NIGHT_BRIGHTNESS;
        c = mix(night, c, day);
        // sunset: warm towards the sun, pink on the other side
        float toSun = dot(normalize(d.xz + 1e-4), normalize(s.xz + 1e-4)) * 0.5 + 0.5;
        vec3 glow = mix(vec3(0.60, 0.26, 0.46), vec3(1.25, 0.42, 0.10), toSun * toSun);
        c = mix(c, glow, dusk * SUNSET_STRENGTH * exp(-up * mix(6.0, 3.2, toSun)) * 0.85);
        vec3 grey = vec3(luma(c)) * vec3(0.72, 0.78, 0.86);
        return mix(c, grey, rainStrength * 0.85);
    #endif
}

float stars(vec3 d) {
    vec3 a = abs(d);
    vec2 uv = a.y > max(a.x, a.z) ? d.xz / a.y : (a.x > a.z ? d.zy / a.x + 11.0 : d.xy / a.z + 23.0);
    uv *= 42.0;
    vec2 cell = floor(uv);
    float h = hash12(cell);
    if (h < 0.962) return 0.0;
    vec2 q = fract(uv) - 0.5 - (vec2(hash12(cell + 5.1), hash12(cell + 9.7)) - 0.5) * 0.6;
    float size = mix(0.07, 0.17, fract(h * 917.0));
    float twinkle = 0.75 + 0.25 * sin(frameTimeCounter * (1.0 + fract(h * 37.0) * 2.0) + h * 80.0);
    return step(abs(q.x) + abs(q.y), size) * twinkle;
}

// Flat-shaded drawn clouds: x = coverage, y = lit part
vec2 toonClouds(vec3 d) {
    if (d.y < 0.03) return vec2(0.0);
    vec2 p = (cameraPosition.xz + d.xz / d.y * 170.0) * 0.0085 + frameTimeCounter * vec2(0.0090, 0.0024) * CLOUD_SPEED;
    vec2 stretch = vec2(0.62, 1.0);
    float n = fbm(p * stretch);
    float limit = mix(0.80, 0.42, saturate(CLOUD_AMOUNT + rainStrength * 0.35));
    float edge = 0.004 + 0.03 / (1.0 + d.y * 40.0);
    float cover = smoothstep(limit - edge, limit + edge, n);
    if (cover <= 0.0) return vec2(0.0);
    vec2 toLight = normalize(lightDir().xz + 1e-4) * 0.16;
    float lit = smoothstep(-0.015, 0.015, n - fbm((p + toLight) * stretch) + 0.035);
    return vec2(cover * smoothstep(0.03, 0.16, d.y), lit);
}
vec3 cloudColor(float lit) {
    #ifdef CUSTOM_CLOUDS
        vec3 tint = rgb255(CLOUD_R, CLOUD_G, CLOUD_B);
    #else
        vec3 tint = vec3(1.0);
    #endif
    tint *= mix(0.35, 1.0, smoothstep(-0.20, 0.05, sunDir().y)); // only a hint of them at night
    return tint * (ambientLight() / AMBIENT_STRENGTH * 1.25 + directLight() / SUN_STRENGTH * mix(0.12, 0.80, lit));
}

// Square sun or moon like in the game. xy = place on the square (-1..1 is inside), z = distance from the middle in squares.
vec3 onSquare(vec3 d, vec3 body, float size) {
    if (dot(d, body) <= 0.0) return vec3(99.0);
    float a = radians(sunPathRotation);
    vec3 axis = vec3(0.0, sin(a), cos(a)); // the sky turns around this line
    vec2 p = vec2(dot(d, axis), dot(d, cross(axis, body))) / (dot(d, body) * size);
    return vec3(p, max(abs(p.x), abs(p.y)));
}
float squareHalo(float z) { return (step(z, 1.55) * 0.45 + step(z, 2.1) * 0.33 + step(z, 2.7) * 0.22); }

vec3 fullSky(vec3 d, bool discs) {
    vec3 c = skyGradient(d);
    #if defined END
        #ifdef STARS
            c += stars(d) * vec3(0.8, 0.6, 1.0);
        #endif
    #elif !defined NETHER
        vec3 s = sunDir();
        float clear = 1.0 - rainStrength;
        float day = dayAmount(s.y);
        #ifdef STARS
            c += stars(d) * (1.0 - day) * (1.0 - day) * clear * smoothstep(-0.02, 0.06, d.y) * vec3(0.90, 0.95, 1.0);
        #endif
        float sd = dot(d, s), md = dot(d, -s);
        vec3 warm = mix(vec3(1.0, 0.45, 0.15), vec3(1.0, 0.90, 0.68), smoothstep(0.0, 0.35, s.y));
        #ifdef SQUARE_SUN
            vec3 sq = onSquare(d, s, 0.060), mq = onSquare(d, -s, 0.058);
            float up = smoothstep(-0.03, 0.0, d.y) * clear;
            c += warm * squareHalo(sq.z) * 0.13 * up;
            c += vec3(0.25, 0.35, 0.60) * squareHalo(mq.z) * 0.018 * up * (1.0 - day);
            c += warm * pow(max(sd, 0.0), 24.0) * 0.07 * clear * smoothstep(-0.12, 0.05, s.y);
            if (discs) {
                if (sq.z < 1.0) c = mix(c, warm * 4.0, up);
                if (mq.z < 1.0) {
                    float hidden = 1.0 - abs(float(moonPhase) - 4.0) / 4.0;
                    float lit = step((moonPhase < 4 ? mq.y : -mq.y), 1.0 - 2.0 * hidden);
                    vec2 cell = floor((mq.xy + 1.0) * 4.0);
                    float tone = (hash12(cell + 3.0) > 0.72 ? 0.72 : 1.0) * (mq.z > 0.75 ? 0.80 : 1.0); // spots and rim
                    c = mix(c, vec3(0.80, 0.86, 1.0) * mix(0.012, tone, lit), up * (1.0 - day));
                }
            }
        #else
        c += warm * (pow(max(sd, 0.0), 24.0) * 0.16 + pow(max(sd, 0.0), 220.0) * 0.30) * clear * smoothstep(-0.12, 0.05, s.y);
        c += vec3(0.25, 0.35, 0.65) * pow(max(md, 0.0), 160.0) * 0.14 * clear * (1.0 - day);
        if (discs) {
            float above = smoothstep(-0.03, 0.0, d.y);
            c = mix(c, warm * 5.0, smoothstep(0.99865, 0.99885, sd) * clear * above);
            // moon with its phase: a second circle takes a bite out of it
            float m = smoothstep(0.99920, 0.99935, md);
            vec3 side = normalize(cross(vec3(0.0, 0.0, 1.0), -s));
            float shift = (1.0 - abs(float(moonPhase) - 4.0) / 4.0) * 0.045;
            shift = 0.082 - shift * 2.4;
            float bite = moonPhase == 0 ? 0.0 : smoothstep(0.99920, 0.99935, dot(d, normalize(-s + side * (moonPhase < 4 ? shift : -shift))));
            c = mix(c, vec3(0.95, 0.98, 1.10) * 1.5, m * (1.0 - bite) * clear * above * (1.0 - day));
        }
        #endif
        #if CLOUDS == 2
            vec2 cl = toonClouds(d);
            c = mix(c, cloudColor(cl.y), cl.x * CLOUD_ALPHA);
        #endif
    #endif
    return c;
}

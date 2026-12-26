// Shared by every program: settings, uniforms, maths and coordinate helpers.
#include "/lib/settings.glsl"

uniform sampler2D gtexture, lightmap, noisetex;
uniform sampler2D colortex0, colortex1, colortex2, colortex3, colortex4, colortex5, colortex6, colortex7, colortex8;
uniform sampler2D depthtex0, depthtex1;
uniform sampler2DShadow shadowtex0;
uniform mat4 gbufferProjection, gbufferProjectionInverse, gbufferPreviousProjection;
uniform mat4 gbufferModelView, gbufferModelViewInverse, gbufferPreviousModelView;
uniform mat4 shadowModelView, shadowProjection;
uniform vec3 cameraPosition, previousCameraPosition, sunPosition, moonPosition, shadowLightPosition;
uniform vec3 skyColor, fogColor;
uniform vec4 entityColor;
uniform vec4 lightningBoltPosition;
uniform ivec2 eyeBrightnessSmooth;
uniform float near, far, viewWidth, viewHeight, frameTime, frameTimeCounter, rainStrength, wetness;
uniform float nightVision, blindness, darknessFactor, darknessLightFactor, screenBrightness, centerDepthSmooth, alphaTestRef;
uniform int isEyeInWater, frameCounter, heldBlockLightValue, heldBlockLightValue2, entityId, blockEntityId, renderStage, moonPhase, worldTime;

/*
const int colortex0Format = RGBA16F;        // scene, linear light
const int colortex1Format = RGBA16;         // xy world normal, z sky light (for water: its colour filter), w material
const int colortex2Format = RGBA32F;        // late entities, see lib/ink.glsl
const int colortex3Format = R11F_G11F_B10F; // bloom source
const int colortex4Format = RGBA16F;        // solid world before glass and water (a = 1 once it is ready)
const int colortex5Format = RGBA16F;        // previous frame, for temporal anti-aliasing
const int colortex6Format = R8;             // ambient occlusion
const int colortex7Format = RGBA32F;        // glass, ice and slime: xy world normal, z colour, w depth; only for their outlines
const int colortex8Format = RGBA16F;        // light added by glass in front of water, which the water must not filter
*/
const bool colortex5Clear = false;
const vec4 colortex0ClearColor = vec4(0.0, 0.0, 0.0, 1.0);
const vec4 colortex1ClearColor = vec4(0.0, 0.0, 0.0, 0.0); // the default is white, which would mean water
const vec4 colortex2ClearColor = vec4(0.0, 0.0, 0.0, 1.0);
const vec4 colortex4ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
const vec4 colortex8ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
const vec4 colortex7ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
const vec4 colortex6ClearColor = vec4(1.0, 1.0, 1.0, 1.0);

// materials stored in colortex1.w
#define MAT_NONE 0.0
#define MAT_SOLID 0.2
#define MAT_PLANT 0.4
#define MAT_HAND 0.6
#define MAT_TEXT 0.8
#define MAT_WATER 1.0 // must be 1: it is also the opacity that lets water, but not glass, replace what is stored (see shaders.properties)
#define IS_MAT(x, m) (abs((x) - (m)) < 0.05)

#define saturate(x) clamp(x, 0.0, 1.0)
const float PI = 3.14159265;
vec2 pixel() { return 1.0 / vec2(viewWidth, viewHeight); }
vec3 toLinear(vec3 c) { return pow(max(c, 0.0), vec3(2.2)); }
vec3 toDisplay(vec3 c) { return pow(max(c, 0.0), vec3(1.0 / 2.2)); }
vec3 rgb255(float r, float g, float b) { return toLinear(vec3(r, g, b) / 255.0); }
float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

float hash12(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}
float hash13(vec3 p) {
    p = fract(p * 0.1031);
    p += dot(p, p.zyx + 31.32);
    return fract((p.x + p.y) * p.z);
}
float noise2(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash12(i), hash12(i + vec2(1, 0)), f.x),
               mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
    float s = 0.0, a = 0.5;
    for (int i = 0; i < 4; i++) { s += a * noise2(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; }
    return s / 0.9375;
}
float screenNoise(vec2 px) { return fract(52.9829189 * fract(dot(px, vec2(0.06711056, 0.00583715)))); }

vec2 packNormal(vec3 n) {
    n /= abs(n.x) + abs(n.y) + abs(n.z);
    vec2 e = n.z >= 0.0 ? n.xy : (1.0 - abs(n.yx)) * vec2(n.x >= 0.0 ? 1.0 : -1.0, n.y >= 0.0 ? 1.0 : -1.0);
    return e * 0.5 + 0.5;
}
vec3 unpackNormal(vec2 e) {
    e = e * 2.0 - 1.0;
    vec3 n = vec3(e, 1.0 - abs(e.x) - abs(e.y));
    float t = max(-n.z, 0.0);
    n.xy -= vec2(n.x >= 0.0 ? t : -t, n.y >= 0.0 ? t : -t);
    return normalize(n);
}

// Colour of water from the tint of its biome: blue in most, a murky grey green in swamps. A clean version of the tint, not fully
// saturated: the tint alone is violet in blue water and yellow in swamps, because the game expects a texture to darken it.
vec3 waterColor(vec3 tint) {
    vec3 c = toLinear(tint * vec3(0.16, 0.64, 0.72));
    return mix(vec3(luma(c)), c, 0.92);
}
// Colour filter of water: red and blue compared to green, in one number. Blending has a single opacity for all colours, so
// water.glsl blends with the opacity for green and late.glsl multiplies by this afterwards, once per pixel.
float packFilter(vec3 through) {
    vec2 q = clamp(through.rb / max(through.g, 1e-5), 0.3, 6.0); // limited, so that two faces of water in a row cannot go wrong
    q = round(sqrt(q / 6.0) * 255.0);
    return (q.x * 256.0 + q.y) / 65535.0;
}
vec3 unpackFilter(float z) {
    float v = round(z * 65535.0);
    vec2 q = vec2(floor(v / 256.0), mod(v, 256.0)) / 255.0;
    q = q * q * 6.0;
    return vec3(q.x, 1.0, q.y);
}

// One over the distance in front of the camera. It is linear in the depth buffer and, unlike the distance itself,
// a flat surface is a flat plane in it from any angle. That is what keeps outlines off flat ground.
float invZ(float depth) { return gbufferProjectionInverse[2][3] * (depth * 2.0 - 1.0) + gbufferProjectionInverse[3][3]; }
float viewDistance(float depth) { return 1.0 / max(invZ(depth), 1e-6); }
vec3 viewPos(vec2 uv, float depth) {
    vec4 p = gbufferProjectionInverse * vec4(vec3(uv, depth) * 2.0 - 1.0, 1.0);
    return p.xyz / p.w;
}
vec3 toPlayer(vec3 view) { return mat3(gbufferModelViewInverse) * view + gbufferModelViewInverse[3].xyz; }
vec3 worldDir(vec3 view) { return normalize(mat3(gbufferModelViewInverse) * view); }

vec2 reproject(vec2 uv, float depth) {
    vec3 p = toPlayer(viewPos(uv, depth));
    if (depth < 1.0) p += cameraPosition - previousCameraPosition;
    vec4 c = gbufferPreviousProjection * (gbufferPreviousModelView * vec4(p, 1.0));
    return c.xy / c.w * 0.5 + 0.5;
}

// Moves the picture by part of a pixel each frame; temporal anti-aliasing averages it out.
vec4 jitter(vec4 clip) {
    #if AA == 2
        int i = frameCounter % 8 + 1;
        vec2 h = vec2(0.0);
        float f = 1.0; int k = i;
        for (int n = 0; n < 4; n++) { f *= 0.5; h.x += f * float(k % 2); k /= 2; }
        f = 1.0; k = i;
        for (int n = 0; n < 3; n++) { f /= 3.0; h.y += f * float(k % 3); k /= 3; }
        clip.xy += (h - 0.5) * 2.0 * pixel() * clip.w;
    #endif
    return clip;
}

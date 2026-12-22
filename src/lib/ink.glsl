// Outlines. The same edge finder is used for the solid world (deferred1) and for players and NPCs, which
// Minecraft draws later (composite).
// colortex2: r = text (never outlined), g = opacity of a late entity, b = its own depth,
//            a = how much shows through the glass or water in front of it (1 = nothing in front).
vec2 inkStep() { return pixel() * CEL_THICKNESS * max(viewHeight / 1080.0, 0.75); }

// size in blocks of the jump between the middle and two opposite neighbours; 0 on any flat surface
float jump(float mid, float a, float b) {
    float m = max(mid, max(a, b));
    return abs(2.0 * mid - a - b) / (m * m);
}
float jumpLimit(float dist) { return 0.055 + dist * 0.0035 + dist * dist * 0.000004; }

vec3 inkColor(vec3 c, float amount) {
    #ifdef CEL_COLORED
        vec3 ink = c * c / (luma(c) + 0.05) * 0.10;
    #else
        vec3 ink = c * 0.015;
    #endif
    return mix(c, ink, amount * CEL_STRENGTH);
}

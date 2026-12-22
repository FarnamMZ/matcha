// deferred: soft shade where surfaces meet
#include "/lib/common.glsl"
in vec2 uv;
/* RENDERTARGETS: 6 */
layout(location = 0) out vec4 outColor;
void main() {
    float depth = texture(depthtex0, uv).x;
    vec4 data = texture(colortex1, uv);
    outColor = vec4(1.0);
    if (depth >= 1.0 || depth < 0.56 || IS_MAT(data.w, MAT_TEXT)) return;
    vec3 p = viewPos(uv, depth);
    vec3 n = mat3(gbufferModelView) * unpackNormal(data.xy);
    p += n * 0.02 * (1.0 - p.z * 0.04);
    float spin = screenNoise(gl_FragCoord.xy + float(frameCounter % 8) * (AA == 2 ? 5.588 : 0.0)) * 2.0 * PI;
    float hits = 0.0;
    vec3 t = normalize(abs(n.y) < 0.9 ? cross(n, vec3(0, 1, 0)) : cross(n, vec3(1, 0, 0)));
    vec3 b = cross(n, t);
    for (int i = 0; i < AO_SAMPLES; i++) {
        float k = (float(i) + 0.5) / float(AO_SAMPLES);
        float a = float(i) * 2.399963 + spin, z = sqrt(1.0 - k * 0.92), r = sqrt(k * 0.92);
        vec3 s = p + (t * cos(a) * r + b * sin(a) * r + n * z) * 0.75 * mix(0.15, 1.0, fract(float(i) * 0.618 + 0.3));
        vec4 c = gbufferProjection * vec4(s, 1.0);
        float d = viewDistance(textureLod(depthtex0, c.xy / c.w * 0.5 + 0.5, 0.0).x);
        float diff = -s.z - d;
        hits += step(0.01, diff) * smoothstep(1.4, 0.5, diff);
    }
    float ao = 1.0 - hits / float(AO_SAMPLES) * AO_AMOUNT;
    outColor = vec4(mix(ao, 1.0, smoothstep(40.0, 90.0, -p.z)));
}

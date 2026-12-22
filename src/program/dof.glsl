// composite1: depth of field
#include "/lib/common.glsl"
in vec2 uv;
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;
float blurAt(float d) {
    if (d < 0.56) return 0.0;
    float z = min(viewDistance(d), far);
    #if DOF_MODE == 1
        return smoothstep(DOF_RANGE * 0.35, DOF_RANGE, z);
    #else
        float f = min(viewDistance(max(centerDepthSmooth, 0.57)), far);
        return saturate(abs(z - f) / z * 1.4 - 0.12);
    #endif
}
void main() {
    vec3 c = texture(colortex0, uv).rgb;
    float own = blurAt(texture(depthtex0, uv).x);
    float r = own * DOF_STRENGTH * viewHeight / 1080.0 * 6.0;
    if (r > 0.4) {
        float w = 1.0;
        for (int i = 1; i <= 24; i++) {
            float a = float(i) * 2.399963;
            vec2 q = uv + vec2(cos(a), sin(a)) * sqrt(float(i) / 24.0) * r * pixel();
            float k = max(blurAt(textureLod(depthtex0, q, 0.0).x), 0.02); // sharp things do not smear into the blur
            c += min(textureLod(colortex0, q, 0.0).rgb, 4.0) * k; w += k;
        }
        c /= w;
    }
    outColor = vec4(c, 1.0);
}

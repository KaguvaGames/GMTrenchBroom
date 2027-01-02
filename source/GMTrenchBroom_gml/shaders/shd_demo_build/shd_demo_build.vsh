// A level that builds itself: each block flies to its place at its own moment. The rest is what shd_trenchbroom does
attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord0;
attribute vec2 in_TextureCoord1;
attribute vec4 in_TextureCoord2; // the middle of the block, and when it comes

varying vec2 v_uv;
varying vec2 v_light;
varying vec4 v_color;
varying vec3 v_far;
varying vec3 v_normal;
varying float v_new;

uniform vec4 u_build;           // seconds, how long one block flies, from how high

void main()
{
    float t = clamp((u_build.x - in_TextureCoord2.w) / u_build.y, 0.0, 1.0), rest = pow(1.0 - t, 3.0), age = u_build.x - in_TextureCoord2.w - u_build.y * 0.8;
    vec3 mid = in_TextureCoord2.xyz, p = (in_Position - mid) * smoothstep(0.0, 0.45, t);
    vec3 dice = fract(sin(mid.xyz * vec3(12.99, 78.23, 37.72) + mid.yzx) * 4375.85) - 0.5;
    float a = rest * dice.x * 5.0, b = rest * dice.y * 3.5;
    p.xy = vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
    p.xz = vec2(p.x * cos(b) - p.z * sin(b), p.x * sin(b) + p.z * cos(b));
    p += mid + vec3(dice.zx * u_build.z * 1.3, u_build.z * (1.0 + dice.y)) * rest;
    vec4 place = vec4(p, 1.0);
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * place;
    if (t <= 0.0) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
    v_far = (gm_Matrices[MATRIX_WORLD_VIEW] * place).xyz;
    v_uv = in_TextureCoord0;
    v_light = in_TextureCoord1;
    v_normal = in_Normal;
    v_new = in_TextureCoord2.w < -50.0 ? 0.0 : (age > 0.0 ? exp(-age * 5.0) : smoothstep(0.0, 0.3, t));
    v_color = vec4(in_Colour.rgb * (0.88 + 0.12 * in_Normal.z + 0.06 * abs(in_Normal.x)), in_Colour.a);
}

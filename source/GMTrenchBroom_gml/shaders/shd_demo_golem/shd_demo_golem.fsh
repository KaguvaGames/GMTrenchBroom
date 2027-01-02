// See the .vsh
precision highp float;
varying vec2 v_uv;
varying vec3 v_normal;
varying vec3 v_far;
varying vec3 v_place;
uniform vec4 u_rect;    // the place of the picture on its texture page
uniform vec4 u_lit;     // the light here; how much it shines by itself
uniform vec4 u_eye;     // the camera; the height of its feet
uniform vec3 u_fog_color;
uniform vec2 u_fog;
void main()
{
    vec3 n = normalize(v_normal), c = texture2D(gm_BaseTexture, u_rect.xy + fract(v_uv) * u_rect.zw).rgb, e = normalize(u_eye.xyz - v_place);
    float up = v_place.z - u_eye.w, side = 0.5 + 0.5 * dot(n, normalize(vec3(-0.45, 0.35, 0.75))), rim = pow(1.0 - max(0.0, dot(n, e)), 3.0);
    vec3 here = u_lit.rgb / (1.0 + 0.9 * max(u_lit.r, max(u_lit.g, u_lit.b)));
    vec3 light = here * (0.35 + 1.15 * side * side) * smoothstep(-30.0, 46.0, up) + vec3(1.0, 0.34, 0.10) * (0.20 * max(0.0, -n.z) + 0.34 * max(0.0, abs(n.y) - 0.3) * (1.0 - smoothstep(0.0, 110.0, up)) + 0.25 * rim);
    c = mix(c * light * 1.75, vec3(0.42, 0.92, 1.0) * 1.15, u_lit.w);
    gl_FragColor = vec4(mix(c, u_fog_color, clamp((length(v_far) - u_fog.x) * u_fog.y, 0.0, 1.0)), 1.0);
}

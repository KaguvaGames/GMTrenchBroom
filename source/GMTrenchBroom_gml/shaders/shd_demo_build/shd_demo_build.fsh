// shd_trenchbroom, and two things more: how bright a new block shines, and plain light before the lamps go on
precision highp float;

uniform vec4 u_b_rect;         // the picture's place on its texture page: x, y, width, height
uniform vec4 u_b_look;         // brightness; alpha; holes: below this alpha there is nothing; half a pixel of the page when the picture
                                // shares it (0: it has its own). Less than 0: no light picture, and -1 - the same
uniform vec3 u_b_fog_color;
uniform vec2 u_b_fog;          // start, 1 / length
uniform sampler2D u_b_light;

varying vec2 v_uv;
varying vec2 v_light;
varying vec4 v_color;
varying vec3 v_far;
varying vec3 v_normal;
varying float v_new;
uniform vec2 u_on;               // the lamps: 0 off, 1 on; how much new blocks shine

void main()
{
    bool lit = u_b_look.w > -0.5;
    float edge = lit ? u_b_look.w : -1.0 - u_b_look.w;
    vec2 at = v_uv;
    if (edge > 0.0) at = u_b_rect.xy + clamp(fract(v_uv), edge, 1.0 - edge) * u_b_rect.zw;
    vec4 color = texture2D(gm_BaseTexture, at) * v_color;
    if (color.a < u_b_look.z) discard;
    vec3 plain = vec3(0.34, 0.38, 0.52) + 0.34 * max(0.0, v_normal.z) + vec3(0.16, 0.13, 0.08) * max(0.0, dot(v_normal, vec3(-0.75, 0.6, 0.2)));
    color.rgb *= mix(plain, lit ? texture2D(u_b_light, v_light).rgb * 2.0 : vec3(1.0), u_on.x);
    color.rgb *= u_b_look.x;
    color.rgb = mix(color.rgb, color.rgb * 1.15 + vec3(1.0, 0.58, 0.20) * 0.36, v_new * u_on.y);
    float fog = clamp((length(v_far) - u_b_fog.x) * u_b_fog.y, 0.0, 1.0);
    gl_FragColor = vec4(mix(color.rgb, u_b_fog_color, fog), u_b_look.z > 0.0 ? 1.0 : color.a * u_b_look.y);
}

// Uniforms have names of their own: on Windows one that both shaders declare reaches only the vertex shader
precision highp float;

uniform vec4 u_tb_rect;         // the picture's place on its texture page: x, y, width, height
uniform vec4 u_tb_look;         // brightness; alpha; holes: below this alpha there is nothing; half a pixel of the page when the picture
                                // shares it (0: it has its own). Less than 0: no light picture, and -1 - the same
uniform vec3 u_tb_fog_color;
uniform vec2 u_tb_fog;          // start, 1 / length
uniform sampler2D u_tb_light;

varying vec2 v_uv;
varying vec2 v_light;
varying vec4 v_color;
varying vec3 v_far;

void main()
{
    bool lit = u_tb_look.w > -0.5;
    float edge = lit ? u_tb_look.w : -1.0 - u_tb_look.w;
    vec2 at = v_uv;
    if (edge > 0.0) at = u_tb_rect.xy + clamp(fract(v_uv), edge, 1.0 - edge) * u_tb_rect.zw;
    vec4 color = texture2D(gm_BaseTexture, at) * v_color;
    if (color.a < u_tb_look.z) discard;
    if (lit) color.rgb *= texture2D(u_tb_light, v_light).rgb * 2.0;
    color.rgb *= u_tb_look.x;
    float fog = clamp((length(v_far) - u_tb_fog.x) * u_tb_fog.y, 0.0, 1.0);
    gl_FragColor = vec4(mix(color.rgb, u_tb_fog_color, fog), u_tb_look.z > 0.0 ? 1.0 : color.a * u_tb_look.y);
}

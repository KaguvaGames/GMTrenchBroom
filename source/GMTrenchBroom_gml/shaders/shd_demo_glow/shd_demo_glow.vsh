// Flames and halos turn to the camera; glass and beams stand where they are
attribute vec3 in_Position;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord0;
attribute vec2 in_TextureCoord1;
attribute vec2 in_TextureCoord2;
varying vec2 v_at;
varying vec2 v_kind;
varying vec2 v_more;
varying vec3 v_color;
uniform vec3 u_right;
uniform vec3 u_up;
void main()
{
    vec3 p = in_Position;
    if (in_TextureCoord1.y < 1.5 || abs(in_TextureCoord1.y - 6.0) < 0.2) p += (u_right * (in_TextureCoord0.x - 0.5) + u_up * (0.5 - in_TextureCoord0.y)) * in_TextureCoord1.x;
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(p, 1.0);
    v_at = in_TextureCoord0;
    v_kind = in_TextureCoord1;
    v_more = in_TextureCoord2;
    v_color = in_Colour.rgb;
}

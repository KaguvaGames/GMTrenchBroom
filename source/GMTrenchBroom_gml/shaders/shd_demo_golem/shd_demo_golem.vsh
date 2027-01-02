// Things of a level that walk about: lit by where they are now, not by the light picture of the level
attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord0;
attribute vec2 in_TextureCoord1;
varying vec2 v_uv;
varying vec3 v_normal;
varying vec3 v_far;
varying vec3 v_place;
void main()
{
    vec4 place = vec4(in_Position, 1.0);
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * place;
    v_far = (gm_Matrices[MATRIX_WORLD_VIEW] * place).xyz;
    v_place = (gm_Matrices[MATRIX_WORLD] * place).xyz;
    v_normal = (gm_Matrices[MATRIX_WORLD] * vec4(in_Normal, 0.0)).xyz;
    v_uv = in_TextureCoord0;
}

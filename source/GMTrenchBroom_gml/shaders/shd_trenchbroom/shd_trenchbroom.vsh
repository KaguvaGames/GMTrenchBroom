// GMTrenchBroom: a level with its light picture and fog
attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord;
attribute vec2 in_TextureCoord1;

varying vec2 v_uv;
varying vec2 v_light;
varying vec4 v_color;
varying vec3 v_far;

void main()
{
    vec4 place = vec4(in_Position, 1.0);
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * place;
    v_far = (gm_Matrices[MATRIX_WORLD_VIEW] * place).xyz;
    v_uv = in_TextureCoord;
    v_light = in_TextureCoord1;
    // sides that look another way are a little different also where no lamp reaches
    v_color = vec4(in_Colour.rgb * (0.88 + 0.12 * in_Normal.z + 0.06 * abs(in_Normal.x)), in_Colour.a);
}

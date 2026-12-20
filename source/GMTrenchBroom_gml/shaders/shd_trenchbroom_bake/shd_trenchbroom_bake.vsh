// GMTrenchBroom: adds one lamp to the light picture
attribute vec3 in_Position;     // pixel of the light picture
attribute vec3 in_Normal;
attribute vec3 in_TextureCoord; // the place in the world
attribute vec3 in_TextureCoord1; // never farther than from here
attribute vec3 in_TextureCoord2; // to here

varying vec3 v_normal;
varying vec3 v_world;
varying vec3 v_from;
varying vec3 v_to;

void main()
{
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(in_Position, 1.0);
    v_normal = in_Normal;
    v_world = in_TextureCoord;
    v_from = in_TextureCoord1;
    v_to = in_TextureCoord2;
}

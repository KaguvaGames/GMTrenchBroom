attribute vec3 in_Position;
varying vec3 v_world;
void main()
{
    v_world = (gm_Matrices[MATRIX_WORLD] * vec4(in_Position, 1.0)).xyz;
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(in_Position, 1.0);
}

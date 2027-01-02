// A sky behind the level: the four corners of the picture carry the way they look
attribute vec3 in_Position;
attribute vec3 in_TextureCoord;
varying vec3 v_way;
void main()
{
    gl_Position = vec4(in_Position.xy, 0.99999, 1.0);
    v_way = in_TextureCoord;
}

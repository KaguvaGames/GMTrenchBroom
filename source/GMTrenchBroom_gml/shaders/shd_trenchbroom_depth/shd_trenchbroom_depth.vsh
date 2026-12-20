// GMTrenchBroom: how far things are from a lamp. Works out the places by itself, so that it is the same on all platforms
attribute vec3 in_Position;

uniform vec3 u_tb_eye;
uniform vec3 u_tb_right;
uniform vec3 u_tb_up;
uniform vec3 u_tb_ahead;
uniform vec4 u_tb_lens;         // size, nearest, 1: a sun, farthest

varying vec4 v_at;              // the way from the lamp / farthest; 1: a sun

void main()
{
    vec3 way = in_Position - u_tb_eye;
    float x = dot(way, u_tb_right), y = dot(way, u_tb_up), z = dot(way, u_tb_ahead);
    if (u_tb_lens.z > 0.5)
    {
        gl_Position = vec4(x * u_tb_lens.x, y * u_tb_lens.x, z / u_tb_lens.w, 1.0);
        v_at = vec4(z / u_tb_lens.w, 0.0, 0.0, 1.0);
    }
    else
    {
        // a little farther than the light goes, so that nothing is cut off there
        float most = u_tb_lens.w * 4.0;
        gl_Position = vec4(x * u_tb_lens.x, y * u_tb_lens.x, (z - u_tb_lens.y) * most / (most - u_tb_lens.y), z);
        v_at = vec4(way / u_tb_lens.w, 0.0);
    }
}

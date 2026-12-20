precision highp float;

uniform vec3 u_tb_eye;
uniform vec3 u_tb_right;
uniform vec3 u_tb_up;
uniform vec3 u_tb_ahead;
uniform vec4 u_tb_lens;         // size, 1 or -1: which way up surfaces are, 1: a sun, farthest
uniform vec3 u_tb_size;         // a pixel of the shadow picture, one unit of the editor, width of such a pixel in the world (lamps: at distance 1)
uniform vec4 u_tb_color;        // colour, strength
uniform vec3 u_tb_spot;         // where a spot looks
uniform vec2 u_tb_cone;         // cosine of its edge, 1 / softness
uniform sampler2D u_tb_map;

varying vec3 v_normal;
varying vec3 v_world;
varying vec3 v_from;
varying vec3 v_to;

float lit(vec2 at, float depth)
{
    return dot(texture2D(u_tb_map, clamp(at, vec2(u_tb_size.x * 0.5), vec2(1.0 - u_tb_size.x * 0.5))).rgb, vec3(1.0, 1.0 / 255.0, 1.0 / 65025.0)) < depth ? 0.0 : 1.0;
}

void main()
{
    vec3 normal = normalize(v_normal), way = clamp(v_world, v_from, v_to) - u_tb_eye;
    bool sun = u_tb_lens.z > 0.5;
    float ahead = dot(way, u_tb_ahead), far = length(way);
    // each of the six sides around a lamp lights its own part. Exactly between two, at 45 degrees, only one of them does
    vec3 parts = way * vec3(1.0002, 1.0001, 1.0), most = abs(parts);
    if (!sun && dot(parts, u_tb_ahead) < max(most.x, max(most.y, most.z)) * 0.999999) discard;
    vec3 to_light = sun ? -u_tb_ahead : -way / max(far, 0.0001);
    float slope = dot(normal, to_light);
    if (slope <= 0.0) discard;
    float bright = sun ? u_tb_color.w : max(0.0, u_tb_lens.w - far) * u_tb_color.w;
    if (!sun) bright *= clamp((dot(-to_light, u_tb_spot) - u_tb_cone.x) * u_tb_cone.y, 0.0, 1.0);
    if (bright <= 0.0) discard;
    bright *= 0.5 + 0.5 * slope;

    // the shadow: a little away from the wall, so that it doesn't shade itself
    float pixel = sun ? u_tb_size.z : u_tb_size.z * ahead;
    way += normal * (u_tb_size.y * 0.5 + pixel * 1.5);
    ahead = dot(way, u_tb_ahead);
    vec2 at = vec2(dot(way, u_tb_right), dot(way, u_tb_up)) * u_tb_lens.x;
    if (!sun) at /= max(ahead, 0.0001);
    at = vec2(at.x, at.y * u_tb_lens.y) * 0.5 + 0.5;
    float depth = ((sun ? ahead : length(way)) - u_tb_size.y * 0.5 - pixel) / u_tb_lens.w, sum = 0.0;
    vec2 cell = at / u_tb_size.x - 0.5, part = fract(cell), start = (floor(cell) - 0.5) * u_tb_size.x;
    for (int y = 0; y < 4; y++)
    {
        float wy = y == 0 ? 1.0 - part.y : y == 3 ? part.y : 1.0;
        for (int x = 0; x < 4; x++)
        {
            float wx = x == 0 ? 1.0 - part.x : x == 3 ? part.x : 1.0;
            sum += wx * wy * lit(start + vec2(float(x), float(y)) * u_tb_size.x, depth);
        }
    }
    gl_FragColor = vec4(u_tb_color.rgb * bright * sum / 9.0 * 0.5, 0.0);
}

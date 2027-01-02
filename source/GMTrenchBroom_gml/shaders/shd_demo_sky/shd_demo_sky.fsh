// An evening sky with clouds
precision highp float;
varying vec3 v_way;
uniform vec4 u_sun;     // the way to it; seconds
float dice(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float soft(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(dice(i), dice(i + vec2(1.0, 0.0)), f.x), mix(dice(i + vec2(0.0, 1.0)), dice(i + vec2(1.0, 1.0)), f.x), f.y); }
float cloud(vec2 p) { return soft(p) * 0.5 + soft(p * 2.1 + 7.0) * 0.27 + soft(p * 4.3 + 3.0) * 0.15 + soft(p * 8.9) * 0.08; }
vec3 sky(vec3 d, vec3 sun, float time, float much)
{
    float h = max(d.z, 0.0), near = max(0.0, dot(normalize(vec3(d.xy, 0.0001)), normalize(vec3(sun.xy, 0.0)))), s = max(0.0, dot(d, sun));
    vec3 low = mix(vec3(0.62, 0.48, 0.60), vec3(1.0, 0.60, 0.34), pow(near, 2.0)), c = mix(low, vec3(0.40, 0.42, 0.66), smoothstep(0.0, 0.34, h));
    c = mix(c, vec3(0.13, 0.20, 0.46), smoothstep(0.22, 0.9, h));
    c += vec3(1.0, 0.55, 0.22) * pow(s, 9.0) * 0.16 + vec3(1.0, 0.80, 0.50) * pow(s, 90.0) * 0.20 + vec3(1.2, 1.0, 0.7) * smoothstep(0.9988, 0.9994, s);
    if (d.z > 0.015)
    {
        vec2 p = d.xy / (d.z + 0.12) * 1.5 + time * 0.012;
        float k = cloud(p), a = smoothstep(0.46, 0.74, k) * smoothstep(0.015, 0.14, d.z), lit = clamp((k - cloud(p + sun.xy * 0.22)) * 4.0 + 0.45, 0.0, 1.0);
        c = mix(c, mix(vec3(0.46, 0.36, 0.52), mix(vec3(0.95, 0.74, 0.70), vec3(1.0, 0.70, 0.42), near), lit), a * 0.85 * much);
    }
    return c;
}
void main() { gl_FragColor = vec4(sky(normalize(v_way), u_sun.xyz, u_sun.w, 1.0), 1.0); }

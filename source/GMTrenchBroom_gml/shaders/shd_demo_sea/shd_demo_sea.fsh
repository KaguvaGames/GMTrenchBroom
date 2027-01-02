// The sea with the sky in it, or a lake of lava
precision highp float;
varying vec3 v_world;
uniform vec4 u_sun;     // the way to it; seconds
uniform vec4 u_eye;     // the camera; 0: sea, 1: lava
uniform vec4 u_haze;    // the fog: colour, 1 / how far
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
float wave(vec2 p, float t) { return soft(p * 0.011 + vec2(t * 0.16, t * 0.05)) * 1.5 + soft(p * 0.027 - vec2(t * 0.15, t * 0.22)) * 0.75 + soft(p * 0.071 + vec2(-t * 0.3, t * 0.24)) * 0.3; }
void main()
{
    float t = u_sun.w, far = length(v_world - u_eye.xyz);
    vec2 p = v_world.xy;
    vec3 d = (v_world - u_eye.xyz) / far, c;
    if (u_eye.w > 0.5)
    {
        // islands of dark crust between bright cracks, slowly flowing
        p = p * 0.012 + vec2(soft(p * 0.008 + t * 0.07), soft(p * 0.008 + 9.0 - t * 0.06)) * 1.7;
        float a = abs(soft(p * 1.3 + vec2(t * 0.06, 0.0)) - 0.5) + 0.5 * abs(soft(p * 3.1 - vec2(0.0, t * 0.05)) - 0.5) + 0.2 * abs(soft(p * 7.0) - 0.5), k = 1.0 - smoothstep(0.02, 0.34, a), beat = 0.85 + 0.15 * sin(t * 1.3 + p.x * 2.0);
        c = mix(vec3(0.17, 0.035, 0.02) * (0.6 + soft(p * 9.0)), vec3(1.0, 0.26, 0.03), smoothstep(0.0, 0.6, k) * beat);
        c = mix(c, vec3(1.0, 0.80, 0.30), smoothstep(0.55, 1.0, k) * beat);
    }
    else
    {
        float e = 2.0 + far * 0.004, h = wave(p, t), calm = 1.0 / (1.0 + far * 0.0007);
        vec3 n = normalize(vec3((h - wave(p + vec2(e, 0.0), t)) / e * 5.0 * calm, (h - wave(p + vec2(0.0, e), t)) / e * 5.0 * calm, 1.0)), r = reflect(d, n);
        r.z = abs(r.z);
        float f = 0.04 + 0.96 * pow(1.0 - max(0.0, dot(n, -d)), 5.0);
        c = mix(vec3(0.02, 0.11, 0.17) + vec3(0.02, 0.10, 0.11) * h * 0.5, sky(r, u_sun.xyz, t, 0.7), clamp(f, 0.0, 0.92));
        c += vec3(1.0, 0.62, 0.30) * pow(max(0.0, dot(r, u_sun.xyz)), 260.0) * 2.2;
    }
    gl_FragColor = vec4(mix(c, u_haze.rgb, clamp((far - 700.0) * u_haze.w, 0.0, 1.0)), 1.0);
}

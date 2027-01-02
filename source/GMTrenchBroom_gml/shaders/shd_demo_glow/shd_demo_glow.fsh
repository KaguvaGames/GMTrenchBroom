// 0: a flame, 1: its halo, 2: a beam of light, 3: a window of coloured glass, 4: a tall window, 5: a rose, 6: dust, 7: the shadow of something
precision highp float;
varying vec2 v_at;
varying vec2 v_kind;
varying vec2 v_more;
varying vec3 v_color;
uniform vec2 u_clock; // seconds, strength of the sun
float dice(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float soft(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(dice(i), dice(i + vec2(1.0, 0.0)), f.x), mix(dice(i + vec2(0.0, 1.0)), dice(i + vec2(1.0, 1.0)), f.x), f.y); }
vec3 pick(float k)
{
    k = fract(k) * 5.0;
    if (k < 1.0) return vec3(0.82, 0.07, 0.09);
    if (k < 2.0) return vec3(0.08, 0.20, 0.85);
    if (k < 3.0) return vec3(0.95, 0.62, 0.10);
    if (k < 4.0) return vec3(0.06, 0.55, 0.30);
    return vec3(0.45, 0.12, 0.70);
}
float line(float d, float w) { return smoothstep(w * 0.5, w, d); }
vec3 pane(vec2 p, vec2 size, float seed, float look)
{
    vec2 q = p - size * 0.5;
    float lead = line(min(min(p.x, size.x - p.x), min(p.y, size.y - p.y)) - 9.0, 1.2);
    // small diamonds
    vec2 d = vec2(p.x + p.y, p.x - p.y) / 15.0, cell = floor(d), at = abs(fract(d) - 0.5);
    float edge = (0.5 - max(at.x, at.y)) * 15.0;
    float k = dice(cell + seed);
    vec3 c = mix(v_color * v_color, pick(k + seed * 0.37), 0.42) * (0.55 + 0.75 * dice(cell + 7.0 + seed));
    float dark = line(edge, 1.3);
    // round pictures, one over the other
    float step_y = look > 3.5 ? 44.0 : 50.0, yy = mod(q.y + step_y * 0.5, step_y) - step_y * 0.5, row = floor((q.y + step_y * 0.5) / step_y), r = length(vec2(q.x, yy));
    if (r < step_y * 0.46)
    {
        float a = atan(yy, q.x) / 6.2832 * 8.0, part = floor(a), ring = r / step_y;
        c = ring < 0.15 ? vec3(1.0, 0.80, 0.30) : pick(mod(part, 2.0) * 0.4 + row * 0.2 + seed * 0.61) * (0.8 + 0.5 * dice(vec2(part, row)));
        if (ring > 0.37) c = mix(v_color, vec3(1.0, 0.85, 0.5), 0.35);
        dark = line(abs(ring - 0.15) * step_y, 1.2) * line(abs(ring - 0.37) * step_y, 1.2) * line(step_y * 0.46 - r, 1.2);
        if (ring > 0.15 && ring < 0.37) dark *= line((0.5 - abs(fract(a) - 0.5)) * r * 0.785, 1.2);
    }
    vec3 border = pick(floor((p.y + p.x) / 12.0) * 0.4 + seed * 0.2);
    if (min(min(p.x, size.x - p.x), min(p.y, size.y - p.y)) < 9.0) { c = border; dark = line(abs(fract((p.y + p.x) / 12.0) - 0.0) * 12.0, 1.2); }
    return c * dark * lead * (0.8 + 0.35 * soft(p * 0.35));
}
vec3 rose(vec2 p, vec2 size)
{
    vec2 q = (p - size * 0.5) / (size.x * 0.5);
    float r = length(q), a = atan(q.y, q.x) / 6.2832, unit = size.x * 0.5;
    if (r < 0.17) return mix(vec3(1.0, 0.86, 0.45), pick(floor(a * 6.0) * 0.4), step(0.09, r)) * line(abs(r - 0.09) * unit, 1.4) * line((0.17 - r) * unit, 2.0);
    // twelve petals, a round pane at the end of each, small ones between
    float n = 12.0, s = a * n, part = floor(s), mid = (part + 0.5) / n * 6.2832, side = (fract(s) - 0.5);
    vec2 dir = vec2(cos(mid), sin(mid));
    float along = dot(q, dir), across = abs(dot(q, vec2(-dir.y, dir.x)));
    float petal = 0.125 * smoothstep(0.15, 0.42, along) - across;
    vec3 c = vec3(0.0);
    float dark = 0.0;
    if (along < 0.62 && petal > 0.0) { c = pick(mod(part, 2.0) * 0.4 + 0.05) * (0.75 + 0.6 * dice(vec2(part, floor(along * 14.0)))); dark = line(petal * unit, 2.2) * line((0.62 - along) * unit, 2.0) * line(across * unit, 1.0) * line(abs(fract(along * 7.0) - 0.5) * unit / 7.0, 1.0); }
    float round_ = length(q - dir * 0.77);
    if (round_ < 0.135) { c = round_ < 0.055 ? vec3(1.0, 0.82, 0.35) : pick(mod(part, 3.0) * 0.2 + 0.25) * (0.8 + 0.5 * dice(vec2(floor(atan(q.y - dir.y * 0.77, q.x - dir.x * 0.77) * 1.2732), part))); dark = line((0.135 - round_) * unit, 2.0) * line(abs(round_ - 0.055) * unit, 1.2); }
    float turn = (floor(s + 0.5)) / n * 6.2832;
    float small = length(q - vec2(cos(turn), sin(turn)) * 0.93);
    if (small < 0.055) { c = vec3(0.15, 0.45, 1.0); dark = line((0.055 - small) * unit, 1.8); }
    small = length(q - vec2(cos(turn), sin(turn)) * 0.55);
    if (small < 0.045 && petal < 0.0) { c = vec3(0.95, 0.25, 0.15); dark = line((0.045 - small) * unit, 1.6); }
    return c * dark;
}
void main()
{
    float kind = v_kind.y, t = u_clock.x;
    if (kind > 5.5)
    {
        float r = length(v_at - 0.5) * 2.0, a = max(0.0, 1.0 - r);
        a = kind > 6.5 ? a * (2.0 - a) : a * a * (0.6 + 0.8 * soft(v_at * 4.0 + v_more.x * 9.0));
        gl_FragColor = vec4(v_color, a * v_more.y);
        return;
    }
    if (kind > 2.5)
    {
        vec2 p = v_at * v_more;
        vec3 c = kind > 4.5 ? rose(p, v_more) : pane(p, v_more, v_kind.x, kind);
        gl_FragColor = vec4(c * 1.35 * (0.12 + 0.88 * u_clock.y) + vec3(0.012, 0.012, 0.02), 1.0);
        return;
    }
    if (kind > 1.5)
    {
        float f = v_at.x, edge = min(v_at.y, 1.0 - v_at.y);
        float a = smoothstep(0.0, 0.16, edge) * pow(1.0 - f, 1.25) * smoothstep(0.0, 0.02, f);
        float dust = 0.55 + 0.9 * soft(vec2(f * v_more.y * 0.013 - t * 0.05, v_at.y * 3.0 + v_more.x * 3.0)) * soft(vec2(f * v_more.y * 0.031 + t * 0.07, v_at.y * 7.0 + v_more.x));
        gl_FragColor = vec4(mix(v_color, vec3(1.0, 0.92, 0.8), 0.25) * a * dust * v_kind.x * 0.46 * u_clock.y, 1.0);
        return;
    }
    vec2 q = (v_at - 0.5) * 2.0;
    float beat = 0.86 + 0.14 * sin(t * 11.0 + v_more.x * 5.0) * sin(t * 7.3 + v_more.x * 3.0);
    if (kind > 0.5)
    {
        float r = max(0.0, 1.0 - length(q));
        gl_FragColor = vec4(vec3(1.0, 0.45, 0.14) * r * r * r * 0.34 * beat, 1.0);
        return;
    }
    // the flame: wide below, a moving tip above
    float h = 0.5 - q.y * 0.5, sway = (soft(vec2(v_more.x * 7.0, t * 3.0)) - 0.5) * 0.5 * h * h + (soft(vec2(q.y * 2.0 + t * 5.0, v_more.x)) - 0.5) * 0.28 * h;
    float wide = 0.40 * sqrt(max(0.0, h - 0.08)) * (1.0 - h * 0.98) * 2.3, d = abs(q.x + sway);
    float body = smoothstep(wide, wide * 0.25, d) * step(0.08, h);
    float core = smoothstep(wide * 0.62, 0.0, d) * smoothstep(0.75, 0.15, h);
    gl_FragColor = vec4((vec3(1.0, 0.42, 0.08) * body * 0.95 + vec3(0.55, 0.65, 0.42) * core) * beat, 1.0);
}

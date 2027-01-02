var _dt = demo_dt();
with (obj_demo)
{
    if (walker == undefined) exit;
    var _far = point_distance(other.x, other.y, walker.x, walker.y), _to = point_direction(other.x, other.y, walker.x, walker.y);
    if (other.awake == 0 && _far > 420 && !(film_what == "golems" && film_time > 0)) exit;
    other.awake += _dt;
    with (other)
    {
        var _t = awake - wake;
        if (_t < 0) exit;
        if (_t < _dt * 1.5) other.dust.burst(x, y, z + 10, 26, 46);
        // a shake, then out of the niche, along the way, after him
        var _shake = _t < 0.9 ? dsin(_t * 2600) * (0.9 - _t) * 2.4 : 0;
        angry = clamp(_t * 1.4, 0, 1) * (_far < 260 ? 1 : 0.35);
        var _out = abs(y) > 62 && _t > 0.5, _aim = _out ? point_direction(x, y, x + 40 * sign(other.walker.x - x), 0) : _to, _turn = angle_difference(_aim, facing);
        facing += clamp(_turn, -150 * _dt, 150 * _dt);
        look = lerp(look, clamp(angle_difference(_to, facing), -55, 55), 0.08);
        var _want = _t < 0.7 || _far < 74 * size ? 0 : clamp(1.4 - abs(_turn) / 60, 0, 1) * 62 * (size > 1.5 ? 1.25 : 1) * (1 + 0.5 * clamp((_far - 260) / 300, 0, 1));
        pace = lerp(pace, _want, 1 - exp(-6 * _dt));
        var _before = phase;
        phase += pace * 3.5 / size * _dt;
        x += dcos(facing) * pace * _dt;
        y -= dsin(facing) * pace * _dt;
        // not into each other, and not off the edge of its own part of the way
        var _me = id, _x = x, _y = y;
        with (obj_tb_golem) if (id != _me && awake > wake)
        {
            var _d = point_distance(x, y, _x, _y), _room = 34 * (size + _me.size);
            if (_d < _room && _d > 0.1) { _me.x += (_x - x) / _d * (_room - _d) * 0.12; _me.y += (_y - y) / _d * (_room - _d) * 0.12; }
        }
        x = clamp(x, home < 500 ? -230 : (home < 1100 ? 630 : 1280), home < 500 ? 390 : (home < 1100 ? 980 : 2300));
        if (!_out) y = clamp(y, -58, 58);
        // it pushes who stands in its way
        if (_far < 58 * size && _far > 1) other.walker.move(dcos(_to) * 280, -dsin(_to) * 280, _dt);
        // the dust of its steps
        if (pace > 20 && floor(phase / 180) != floor(_before / 180)) { var _s = dsin(phase) > 0 ? 1 : -1; other.dust.burst(x + dcos(facing) * 14 * size + dsin(facing) * 14 * _s * size, y - dsin(facing) * 14 * size + dcos(facing) * 14 * _s * size, z + 3, 7, 20 * size); other.shake = max(other.shake, size > 1.5 ? 1 : 0.35); }
        pose(abs(dcos(phase)) * 2.4 * pace / 62 + _shake);
    }
}

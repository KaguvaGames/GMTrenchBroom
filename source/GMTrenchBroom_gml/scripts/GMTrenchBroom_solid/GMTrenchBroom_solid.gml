// GMTrenchBroom: collision of its own, for games without a physics extension. Rays, places, standing capsules against the exact
// brushes, and a walker with steps, slopes, jumping and lifts.

/// @ignore The world's brushes in boxes of space, to find those near a place quickly
function __trenchbroom_grid(_level)
{
    var _world = _level.entities[0], _n = array_length(_world.brushes), _b = _level.brushes;
    var _dx = max(_world.x2 - _world.x1, 0), _dy = max(_world.y2 - _world.y1, 0), _dz = max(_world.z2 - _world.z1, 0), _cell = 128 * _level.scale;
    for (var _i = 0; _i < 30; _i++)
    {
        if ((_dx div _cell + 1) * (_dy div _cell + 1) * (_dz div _cell + 1) <= 40000) break;
        _cell *= 1.5;
    }
    var _g = { cell: _cell, x: _world.x1, y: _world.y1, z: _world.z1, w: _dx div _cell + 1, h: _dy div _cell + 1, d: _dz div _cell + 1, cells: undefined, big: [] };
    var _cells = array_create(_g.w * _g.h * _g.d, undefined), _e = 0.1 * _level.scale;   // a little wider, so that a place on the side of a brush finds it
    for (var _i = 0; _i < _n; _i++)
    {
        var _k = _world.brushes[_i], _q = _b[_k];
        var _ax = clamp(floor((_q.x1 - _e - _g.x) / _cell), 0, _g.w - 1), _bx = clamp(floor((_q.x2 + _e - _g.x) / _cell), 0, _g.w - 1);
        var _ay = clamp(floor((_q.y1 - _e - _g.y) / _cell), 0, _g.h - 1), _by = clamp(floor((_q.y2 + _e - _g.y) / _cell), 0, _g.h - 1);
        var _az = clamp(floor((_q.z1 - _e - _g.z) / _cell), 0, _g.d - 1), _bz = clamp(floor((_q.z2 + _e - _g.z) / _cell), 0, _g.d - 1);
        if ((_bx - _ax + 1) * (_by - _ay + 1) * (_bz - _az + 1) > 600) { array_push(_g.big, _k); continue; } // the ground under everything
        for (var _z = _az; _z <= _bz; _z++) for (var _y = _ay; _y <= _by; _y++) for (var _x = _ax; _x <= _bx; _x++)
        {
            var _c = (_z * _g.h + _y) * _g.w + _x;
            if (_cells[_c] == undefined) _cells[_c] = [_k];
            else array_push(_cells[_c], _k);
        }
    }
    _g.cells = _cells;
    _level.__grid = _g;
}

/// @ignore The world's brushes whose boxes touch a box: fills _out from 0 and returns how many
function __trenchbroom_near(_level, _x1, _y1, _z1, _x2, _y2, _z2, _out)
{
    var _g = _level.__grid, _b = _level.brushes, _n = 0, _stamp = _level.__stamp + 1, _big = _g.big;
    _level.__stamp = _stamp;
    for (var _i = 0; _i < array_length(_big); _i++)
    {
        var _q = _b[_big[_i]];
        if (_q.x1 <= _x2 && _q.x2 >= _x1 && _q.y1 <= _y2 && _q.y2 >= _y1 && _q.z1 <= _z2 && _q.z2 >= _z1) { _out[_n] = _q; _n++; }
    }
    var _s = _g.cell, _w = _g.w, _h = _g.h;
    var _ax = max(0, floor((_x1 - _g.x) / _s)), _bx = min(_w - 1, floor((_x2 - _g.x) / _s)), _ay = max(0, floor((_y1 - _g.y) / _s)), _by = min(_h - 1, floor((_y2 - _g.y) / _s));
    var _az = max(0, floor((_z1 - _g.z) / _s)), _bz = min(_g.d - 1, floor((_z2 - _g.z) / _s)), _cells = _g.cells;
    for (var _z = _az; _z <= _bz; _z++) for (var _y = _ay; _y <= _by; _y++)
    {
        var _row = (_z * _h + _y) * _w;
        for (var _x = _ax; _x <= _bx; _x++)
        {
            var _c = _cells[_row + _x];
            if (_c == undefined) continue;
            var _m = array_length(_c);
            for (var _i = 0; _i < _m; _i++)
            {
                var _q = _b[_c[_i]];
                if (_q.stamp == _stamp) continue;
                _q.stamp = _stamp;
                if (_q.x1 <= _x2 && _q.x2 >= _x1 && _q.y1 <= _y2 && _q.y2 >= _y1 && _q.z1 <= _z2 && _q.z2 >= _z1) { _out[_n] = _q; _n++; }
            }
        }
    }
    return _n;
}

/// @ignore Where a line goes into a brush: 0 to 1, or 2 when it doesn't. The plane's place goes to _hit[0], -1: it begins inside
function __trenchbroom_line(_brush, _x1, _y1, _z1, _x2, _y2, _z2, _hit)
{
    var _p = _brush.planes, _n = array_length(_p), _in = -1, _out = 1, _at = -1;
    for (var _i = 0; _i < _n; _i += 4)
    {
        var _nx = _p[_i], _ny = _p[_i + 1], _nz = _p[_i + 2], _d = _p[_i + 3], _a = _nx * _x1 + _ny * _y1 + _nz * _z1 - _d, _b = _nx * _x2 + _ny * _y2 + _nz * _z2 - _d;
        if (_a > 0)
        {
            if (_b >= _a || _b > 0) return 2;
            var _t = _a / (_a - _b);
            if (_t > _in) { _in = _t; _at = _i; }
        }
        else if (_b > 0)
        {
            var _t = _a / (_a - _b);
            if (_t < _out) _out = _t;
        }
    }
    if (_in > _out) return 2;
    _hit[0] = _at;
    return max(0, _in);
}

/// @ignore
function __trenchbroom_blocked(_level, _x1, _y1, _z1, _x2, _y2, _z2)
{
    return trenchbroom_ray(_level, _x1, _y1, _z1, _x2, _y2, _z2, undefined, true) != undefined;
}

/// @func trenchbroom_ray(level, x1, y1, z1, x2, y2, z2, [ignore], [only_seen])
/// @desc The first solid thing on a line: walls, doors and lifts where they are now.
/// @param {Struct.TrenchBroomLevel} level
/// @param {Real} x1
/// @param {Real} y1
/// @param {Real} z1
/// @param {Real} x2
/// @param {Real} y2
/// @param {Real} z2
/// @param {Struct.TrenchBroomEntity} [ignore] an entity it goes through
/// @param {Bool} [only_seen] true: go through what light goes through too: glass, fences, clip, sky. Default false
/// @returns {Struct} undefined: nothing. Otherwise { x, y, z, nx, ny, nz, part (0 to 1 of the way), entity, brush, texture, inside }
function trenchbroom_ray(_level, _x1, _y1, _z1, _x2, _y2, _z2, _ignore = undefined, _only_seen = false)
{
    static _near = [];
    static _hit = [0];
    var _best = 2, _brush = undefined, _plane = -1, _entity = undefined, _es = _level.entities;
    // the world, piece by piece along the line
    var _length = point_distance_3d(_x1, _y1, _z1, _x2, _y2, _z2), _pieces = clamp(ceil(_length / (_level.__grid.cell * 2)), 1, 4096), _world = _es[0];
    if (_ignore != _world && array_length(_world.brushes) > 0)
    {
        for (var _k = 0; _k < _pieces; _k++)
        {
            var _a = _k / _pieces, _b = (_k + 1) / _pieces;
            var _ax = _x1 + (_x2 - _x1) * _a, _ay = _y1 + (_y2 - _y1) * _a, _az = _z1 + (_z2 - _z1) * _a, _bx = _x1 + (_x2 - _x1) * _b, _by = _y1 + (_y2 - _y1) * _b, _bz = _z1 + (_z2 - _z1) * _b;
            var _n = __trenchbroom_near(_level, min(_ax, _bx), min(_ay, _by), min(_az, _bz), max(_ax, _bx), max(_ay, _by), max(_az, _bz), _near);
            for (var _i = 0; _i < _n; _i++)
            {
                var _q = _near[_i];
                if (!_q.solid || (_only_seen && !_q.opaque && !_q.patch)) continue;
                var _t = __trenchbroom_line(_q, _x1, _y1, _z1, _x2, _y2, _z2, _hit);
                if (_t < _best) { _best = _t; _brush = _q; _plane = _hit[0]; _entity = _world; }
            }
            if (_best <= _b) break;
        }
    }
    for (var _k = 1; _k < array_length(_es); _k++)
    {
        var _e = _es[_k], _n = array_length(_e.brushes);
        if (_n == 0 || !_e.solid || _e == _ignore) continue;
        if (_only_seen && trenchbroom_get(_e, "_shadow", "0") != "1") continue;
        var _ax = _x1 - _e.move_x, _ay = _y1 - _e.move_y, _az = _z1 - _e.move_z, _bx = _x2 - _e.move_x, _by = _y2 - _e.move_y, _bz = _z2 - _e.move_z;
        if (_e.turn != 0)
        {
            var _c = dcos(_e.turn), _s = dsin(_e.turn), _u = _ax - _e.x, _v = _ay - _e.y;
            _ax = _e.x + _u * _c - _v * _s;
            _ay = _e.y + _u * _s + _v * _c;
            _u = _bx - _e.x;
            _v = _by - _e.y;
            _bx = _e.x + _u * _c - _v * _s;
            _by = _e.y + _u * _s + _v * _c;
        }
        if (min(_ax, _bx) > _e.x2 || max(_ax, _bx) < _e.x1 || min(_ay, _by) > _e.y2 || max(_ay, _by) < _e.y1 || min(_az, _bz) > _e.z2 || max(_az, _bz) < _e.z1) continue;
        for (var _i = 0; _i < _n; _i++)
        {
            var _q = _level.brushes[_e.brushes[_i]];
            if (!_q.solid || (_only_seen && !_q.opaque && !_q.patch)) continue;
            var _t = __trenchbroom_line(_q, _ax, _ay, _az, _bx, _by, _bz, _hit);
            if (_t < _best) { _best = _t; _brush = _q; _plane = _hit[0]; _entity = _e; }
        }
    }
    if (_best > 1) return undefined;
    var _out = { x: _x1 + (_x2 - _x1) * _best, y: _y1 + (_y2 - _y1) * _best, z: _z1 + (_z2 - _z1) * _best, nx: 0, ny: 0, nz: 0, part: _best, entity: _entity, brush: _brush, texture: "", inside: _plane < 0 };
    if (_plane >= 0)
    {
        var _c = dcos(_entity.turn), _s = dsin(_entity.turn), _u = _brush.planes[_plane], _v = _brush.planes[_plane + 1];
        _out.nx = _u * _c + _v * _s;
        _out.ny = -_u * _s + _v * _c;
        _out.nz = _brush.planes[_plane + 2];
        _out.texture = _level.textures[_brush.faces[_plane div 4].texture].name;
    }
    return _out;
}

/// @func trenchbroom_inside(level, x, y, z)
/// @desc The shape a place is in: a wall, or water.
/// @param {Struct.TrenchBroomLevel} level
/// @param {Real} x
/// @param {Real} y
/// @param {Real} z
/// @returns {Struct} undefined: in the open. Otherwise { entity, brush, texture, solid }
function trenchbroom_inside(_level, _x, _y, _z)
{
    static _near = [];
    for (var _k = 0; _k < array_length(_level.entities); _k++)
    {
        var _e = _level.entities[_k], _n = array_length(_e.brushes), _px = _x - _e.move_x, _py = _y - _e.move_y, _pz = _z - _e.move_z;
        if (_n == 0) continue;
        if (_e.turn != 0)
        {
            var _c = dcos(_e.turn), _s = dsin(_e.turn), _u = _px - _e.x, _v = _py - _e.y;
            _px = _e.x + _u * _c - _v * _s;
            _py = _e.y + _u * _s + _v * _c;
        }
        if (_px < _e.x1 || _px > _e.x2 || _py < _e.y1 || _py > _e.y2 || _pz < _e.z1 || _pz > _e.z2) continue;
        if (_k == 0) _n = __trenchbroom_near(_level, _px, _py, _pz, _px, _py, _pz, _near);
        for (var _i = 0; _i < _n; _i++)
        {
            var _q = _k == 0 ? _near[_i] : _level.brushes[_e.brushes[_i]], _p = _q.planes, _in = true;
            for (var _j = 0; _j < array_length(_p); _j += 4) if (_p[_j] * _px + _p[_j + 1] * _py + _p[_j + 2] * _pz > _p[_j + 3]) { _in = false; break; }
            if (_in) return { entity: _e, brush: _q, texture: _level.textures[_q.faces[0].texture].name, solid: _q.solid && _e.solid };
        }
    }
    return undefined;
}

/// @ignore A standing capsule (a line from _za to _zb at _x, _y, with a radius) against a brush. How deep it is inside, or 0. The way out
/// goes to _hit[0] to _hit[2]
function __trenchbroom_capsule(_brush, _x, _y, _za, _zb, _r, _hit)
{
    var _p = _brush.planes, _n = array_length(_p), _best = -1000000000, _at = 0, _fronts = 0;
    for (var _i = 0; _i < _n; _i += 4)
    {
        var _nz = _p[_i + 2], _s = _p[_i] * _x + _p[_i + 1] * _y + (_nz > 0 ? _nz * _za : _nz * _zb) - _p[_i + 3];
        if (_s >= _r) return 0;
        if (_s > _best) { _best = _s; _at = _i; }
        if (_s > 0) _fronts++;
    }
    if (_fronts == 0)
    {
        // the line itself is in the brush: out through the nearest side
        _hit[0] = _p[_at];
        _hit[1] = _p[_at + 1];
        _hit[2] = _p[_at + 2];
        return _r - _best;
    }
    // the nearest place of the sides that face the line
    var _near = _r * _r, _found = false, _hx = 0, _hy = 0, _hz = 0, _faces = _brush.faces, _length = _zb - _za;
    for (var _i = 0; _i < _n; _i += 4)
    {
        var _nx = _p[_i], _ny = _p[_i + 1], _nz = _p[_i + 2], _s = _nx * _x + _ny * _y + (_nz > 0 ? _nz * _za : _nz * _zb) - _p[_i + 3];
        if (_s <= 0) continue;
        var _q = _faces[_i div 4].points, _m = array_length(_q), _ends = (_nz == 0 && _length > 0) ? 2 : 1;
        // the ends of the line, straight onto the side
        var _inside = false;
        for (var _k = 0; _k < _ends && !_inside; _k++)
        {
            var _z = _nz > 0 ? _za : _zb;
            if (_nz == 0) _z = _k == 0 ? _za : _zb;
            var _px = _x - _nx * _s, _py = _y - _ny * _s, _pz = _z - _nz * _s;
            _inside = true;
            for (var _j = 0; _j < _m; _j += 3)
            {
                var _o = (_j + 3) mod _m, _ex = _q[_o] - _q[_j], _ey = _q[_o + 1] - _q[_j + 1], _ez = _q[_o + 2] - _q[_j + 2], _wx = _px - _q[_j], _wy = _py - _q[_j + 1], _wz = _pz - _q[_j + 2];
                if ((_ey * _wz - _ez * _wy) * _nx + (_ez * _wx - _ex * _wz) * _ny + (_ex * _wy - _ey * _wx) * _nz < 0) { _inside = false; break; }
            }
            if (_inside && _s * _s < _near) { _near = _s * _s; _found = true; _hx = _nx * _s; _hy = _ny * _s; _hz = _nz * _s; }
        }
        if (_inside) continue;
        // its edges: the nearest places of two lines, one of them upright
        for (var _j = 0; _j < _m; _j += 3)
        {
            var _o = (_j + 3) mod _m, _ax = _q[_j], _ay = _q[_j + 1], _az = _q[_j + 2], _ex = _q[_o] - _ax, _ey = _q[_o + 1] - _ay, _ez = _q[_o + 2] - _az;
            var _a = _length * _length, _e = _ex * _ex + _ey * _ey + _ez * _ez, _rx = _x - _ax, _ry = _y - _ay, _rz = _za - _az, _f = _ex * _rx + _ey * _ry + _ez * _rz, _c = _length * _rz, _b = _length * _ez, _u = 0, _t = 0;
            if (_e <= 0) continue;
            if (_a > 0)
            {
                var _d = _a * _e - _b * _b;
                _u = _d > 0.000000001 * _a * _e ? clamp((_b * _f - _c * _e) / _d, 0, 1) : 0;
                _t = (_b * _u + _f) / _e;
                if (_t < 0) { _t = 0; _u = clamp(-_c / _a, 0, 1); }
                else if (_t > 1) { _t = 1; _u = clamp((_b - _c) / _a, 0, 1); }
            }
            else _t = clamp(_f / _e, 0, 1);
            var _gx = _x - _ax - _ex * _t, _gy = _y - _ay - _ey * _t, _gz = _za + _length * _u - _az - _ez * _t, _g = _gx * _gx + _gy * _gy + _gz * _gz;
            if (_g < _near) { _near = _g; _found = true; _hx = _gx; _hy = _gy; _hz = _gz; }
        }
    }
    if (!_found) return 0;
    var _l = sqrt(_near);
    if (_l < _r * 0.00001)
    {
        _hit[0] = _p[_at];
        _hit[1] = _p[_at + 1];
        _hit[2] = _p[_at + 2];
        return _r - _best;
    }
    _hit[0] = _hx / _l;
    _hit[1] = _hy / _l;
    _hit[2] = _hz / _l;
    return _r - _l;
}

/// @ignore The deepest contact of a capsule with the level: _out[0] depth, [1] to [3] the way out, [4] the entity. false: none
function __trenchbroom_touch(_level, _x, _y, _z, _r, _h, _out)
{
    static _near = [];
    static _hit = [0, 0, 0];
    var _za = _z + _r, _zb = _z + max(_h - _r, _r), _deep = 0, _es = _level.entities;
    var _n = __trenchbroom_near(_level, _x - _r, _y - _r, _z, _x + _r, _y + _r, _zb + _r, _near);
    for (var _i = 0; _i < _n; _i++)
    {
        var _q = _near[_i];
        if (!_q.solid) continue;
        var _d = __trenchbroom_capsule(_q, _x, _y, _za, _zb, _r, _hit);
        if (_d > _deep) { _deep = _d; _out[1] = _hit[0]; _out[2] = _hit[1]; _out[3] = _hit[2]; _out[4] = _es[0]; }
    }
    for (var _k = 1; _k < array_length(_es); _k++)
    {
        var _e = _es[_k];
        if (!_e.solid) continue;
        var _m = array_length(_e.brushes);
        if (_m == 0) continue;
        var _px = _x - _e.move_x, _py = _y - _e.move_y, _c = 1, _s = 0;
        if (_e.turn != 0)
        {
            _c = dcos(_e.turn);
            _s = dsin(_e.turn);
            var _u = _px - _e.x, _v = _py - _e.y;
            _px = _e.x + _u * _c - _v * _s;
            _py = _e.y + _u * _s + _v * _c;
        }
        if (_px + _r < _e.x1 || _px - _r > _e.x2 || _py + _r < _e.y1 || _py - _r > _e.y2 || _zb + _r - _e.move_z < _e.z1 || _z - _e.move_z > _e.z2) continue;
        for (var _i = 0; _i < _m; _i++)
        {
            var _q = _level.brushes[_e.brushes[_i]];
            if (!_q.solid) continue;
            var _d = __trenchbroom_capsule(_q, _px, _py, _za - _e.move_z, _zb - _e.move_z, _r, _hit);
            if (_d > _deep) { _deep = _d; _out[1] = _hit[0] * _c + _hit[1] * _s; _out[2] = -_hit[0] * _s + _hit[1] * _c; _out[3] = _hit[2]; _out[4] = _e; }
        }
    }
    _out[0] = _deep;
    return _deep > 0;
}

/// @func trenchbroom_push(level, x, y, z, radius, [height])
/// @desc Pushes something round out of the walls. A ball, or a standing capsule when the height is more than two radii.
/// @param {Struct.TrenchBroomLevel} level
/// @param {Real} x
/// @param {Real} y
/// @param {Real} z its lowest point
/// @param {Real} radius
/// @param {Real} [height] default: a ball
/// @returns {Struct} { x, y, z, hit, nx, ny, nz, entity, stuck }: the free place; the way out of the deepest wall; stuck: there is no room
function trenchbroom_push(_level, _x, _y, _z, _radius, _height = undefined)
{
    static _c = [0, 0, 0, 0, undefined];
    var _out = { x: _x, y: _y, z: _z, hit: false, nx: 0, ny: 0, nz: 0, entity: undefined, stuck: false }, _most = 0, _h = _height ?? _radius * 2, _small = _radius * 0.001;
    for (var _i = 0; _i < 12; _i++)
    {
        if (!__trenchbroom_touch(_level, _out.x, _out.y, _out.z, _radius, _h, _c) || _c[0] <= _small) return _out;
        _out.hit = true;
        if (_c[0] > _most) { _most = _c[0]; _out.nx = _c[1]; _out.ny = _c[2]; _out.nz = _c[3]; _out.entity = _c[4]; }
        _out.x += _c[1] * _c[0];
        _out.y += _c[2] * _c[0];
        _out.z += _c[3] * _c[0];
    }
    _out.stuck = __trenchbroom_touch(_level, _out.x, _out.y, _out.z, _radius, _h, _c) && _c[0] > _radius * 0.02;
    return _out;
}

/// @func trenchbroom_touching(level, x, y, z, radius, [height])
/// @desc The triggers (entities that aren't solid) that something round is in.
/// @param {Struct.TrenchBroomLevel} level
/// @param {Real} x
/// @param {Real} y
/// @param {Real} z its lowest point
/// @param {Real} radius
/// @param {Real} [height]
/// @returns {Array<Struct.TrenchBroomEntity>}
function trenchbroom_touching(_level, _x, _y, _z, _radius, _height = undefined)
{
    static _hit = [0, 0, 0];
    var _out = [], _za = _z + _radius, _zb = _z + max((_height ?? _radius * 2) - _radius, _radius);
    for (var _k = 1; _k < array_length(_level.entities); _k++)
    {
        var _e = _level.entities[_k], _m = array_length(_e.brushes);
        if (_e.solid || _m == 0) continue;
        var _px = _x - _e.move_x, _py = _y - _e.move_y;
        if (_e.turn != 0)
        {
            var _c = dcos(_e.turn), _s = dsin(_e.turn), _u = _px - _e.x, _v = _py - _e.y;
            _px = _e.x + _u * _c - _v * _s;
            _py = _e.y + _u * _s + _v * _c;
        }
        if (_px + _radius < _e.x1 || _px - _radius > _e.x2 || _py + _radius < _e.y1 || _py - _radius > _e.y2 || _zb + _radius - _e.move_z < _e.z1 || _z - _e.move_z > _e.z2) continue;
        for (var _i = 0; _i < _m; _i++)
            if (__trenchbroom_capsule(_level.brushes[_e.brushes[_i]], _px, _py, _za - _e.move_z, _zb - _e.move_z, _radius, _hit) > 0) { array_push(_out, _e); break; }
    }
    return _out;
}

/// @func TrenchBroomWalker(level, x, y, z, [options])
/// @desc Somebody who walks in a level: slides along walls, climbs steps, stands on slopes, falls, rides on lifts. Give it a speed each
///       step with move(); read x, y, z (the soles of the feet) and on_ground.
/// @param {Struct.TrenchBroomLevel} level
/// @param {Real} x
/// @param {Real} y
/// @param {Real} z
/// @param {Struct} [options] radius (16), height (56), step (18, the highest step), slope (46, the steepest ground in degrees),
///        gravity (800). All times the scale of the level when you don't give them
function TrenchBroomWalker(_level, _x, _y, _z, _options = undefined) constructor
{
    var _o = _options ?? {}, _s = _level.scale;
    level = _level;
    x = _x;
    y = _y;
    z = _z;
    vz = 0;                     // speed up. To jump: if (walker.on_ground) walker.vz = 300;
    radius = _o[$ "radius"] ?? 16 * _s;
    height = _o[$ "height"] ?? 56 * _s;
    step = _o[$ "step"] ?? 18 * _s;
    slope = dcos(_o[$ "slope"] ?? 46);
    gravity_z = _o[$ "gravity"] ?? 800 * _s;
    on_ground = false;
    ground = undefined;         // the entity it stands on
    turned = 0;                 // degrees the ground turned it in the last move
    stuck = false;              // squeezed: no room
    __at = [0, 0, 0, 0];        // where it stands on the ground, as the ground sees it
    __c = [0, 0, 0, 0, undefined];
    __base = _z;                // how high its feet were: steps count from there

    /// @ignore Is what it touches the edge of something low enough to step on? Then up, until its round bottom just touches the edge
    static __edge = function()
    {
        var _l = radius - __c[0], _ez = z + radius - __c[3] * _l, _flat = sqrt(__c[1] * __c[1] + __c[2] * __c[2]), _d = _flat * _l;
        if (step <= 0 || _flat < 0.01 || _ez > __base + step + radius * 0.02 || _d >= radius) return false;
        // a little farther in there must be ground
        var _in = _d + radius * 0.05, _px = x - __c[1] / _flat * _in, _py = y - __c[2] / _flat * _in, _hit = trenchbroom_ray(level, _px, _py, _ez + radius * 0.1, _px, _py, _ez - radius * 0.1);
        if (_hit == undefined || _hit.inside || _hit.nz < slope) return false;
        z = _ez + sqrt(radius * radius - _d * _d) - radius;
        return true;
    };

    /// @ignore Out of the walls. Ground pushes straight up, so that one doesn't slide down slopes. Returns whether it touched ground
    static __free = function()
    {
        var _floor = false;
        for (var _i = 0; _i < 8; _i++)
        {
            if (!__trenchbroom_touch(level, x, y, z, radius, height, __c) || __c[0] <= radius * 0.0005) return _floor;
            if (__c[3] >= slope)
            {
                z += __c[0] / __c[3];
                _floor = true;
                ground = __c[4];
                if (vz < 0) vz = 0;
            }
            else if (__c[3] > -0.02 && vz <= 0 && __edge())
            {
                _floor = true;
                ground = __c[4];
                vz = 0;
            }
            else
            {
                x += __c[1] * __c[0];
                y += __c[2] * __c[0];
                z += __c[3] * __c[0];
                if (__c[3] < -0.3 && vz > 0) vz = 0;
            }
        }
        stuck = __trenchbroom_touch(level, x, y, z, radius, height, __c) && __c[0] > radius * 0.1;
        return _floor;
    };

    /// @ignore Down until there is ground, at most so far. false: there is none, and nothing has changed
    static __drop = function(_far)
    {
        var _n = clamp(ceil(_far / (radius * 0.5)), 1, 64), _ox = x, _oy = y, _oz = z, _g = ground, _v = vz;
        for (var _i = 0; _i < _n; _i++)
        {
            z -= _far / _n;
            if (__free()) return true;
        }
        x = _ox;
        y = _oy;
        z = _oz;
        ground = _g;
        vz = _v;
        return false;
    };

    /// @desc Walks. vx, vy: speed in units a second. time: seconds since the last call (delta_time / 1000000)
    static move = function(_vx, _vy, _time)
    {
        _time = clamp(_time, 0, 0.25);
        stuck = false;
        turned = 0;
        // carried by the ground
        if (on_ground && ground != undefined && ground.index > 0 && ground.level == level)
        {
            var _e = ground, _c = dcos(_e.turn), _s = dsin(_e.turn), _u = __at[0] - _e.x, _v = __at[1] - _e.y;
            x = _e.x + _e.move_x + _u * _c + _v * _s;
            y = _e.y + _e.move_y - _u * _s + _v * _c;
            z = __at[2] + _e.move_z;
            turned = _e.turn - __at[3];
        }
        __base = z;
        __free();
        var _dx = _vx * _time, _dy = _vy * _time, _length = point_distance(0, 0, _dx, _dy), _was = on_ground && vz <= 0;
        var _n = clamp(ceil(_length / (radius * 0.5)), 1, 64);
        _dx /= _n;
        _dy /= _n;
        _length /= _n;
        for (var _i = 0; _i < _n && _length > 0; _i++)
        {
            var _ox = x, _oy = y, _oz = z;
            __base = z;
            x += _dx;
            y += _dy;
            __free();
            var _done = ((x - _ox) * _dx + (y - _oy) * _dy) / _length;
            if (_was && step > 0 && _done < _length * 0.85)
            {
                // something in the way: is it a step?
                var _ax = x, _ay = y, _az = z, _ag = ground, _ok = false, _up = step + radius * 0.02;
                x = _ox;
                y = _oy;
                z = _oz + _up;
                if (!__trenchbroom_touch(level, x, y, z, radius, height, __c) || __c[0] < radius * 0.01)
                {
                    var _more = max(1, radius * 0.15 / _length);    // far enough onto it to stand, also in very short moves
                    x += _dx * _more;
                    y += _dy * _more;
                    __free();
                    var _new = ((x - _ox) * _dx + (y - _oy) * _dy) / _length;
                    if (_new > _done + _length * 0.05 && __drop(_up) && z > _oz + radius * 0.01) _ok = true;
                }
                if (!_ok) { x = _ax; y = _ay; z = _az; ground = _ag; }
            }
        }
        // up and down
        __base = z;
        if (_was && vz <= 0)
        {
            vz = 0;
            on_ground = __drop(max(step, radius * 0.1));
        }
        else on_ground = false;
        if (!on_ground)
        {
            var _fall = vz * _time - gravity_z * _time * _time * 0.5;
            vz -= gravity_z * _time;
            var _m = clamp(ceil(abs(_fall) / (radius * 0.5)), 1, 256);
            for (var _i = 0; _i < _m; _i++)
            {
                var _up = vz > 0;
                z += _fall / _m;
                __base = z;
                if (__free() && !_up) { on_ground = true; break; }
                if (_up && vz == 0) break;      // the head
            }
        }
        if (!on_ground) ground = undefined;
        else if (ground != undefined)
        {
            var _e = ground, _c = dcos(_e.turn), _s = dsin(_e.turn), _u = x - _e.move_x - _e.x, _v = y - _e.move_y - _e.y;
            __at[0] = _e.x + _u * _c - _v * _s;
            __at[1] = _e.y + _u * _s + _v * _c;
            __at[2] = z - _e.move_z;
            __at[3] = _e.turn;
        }
    };
}

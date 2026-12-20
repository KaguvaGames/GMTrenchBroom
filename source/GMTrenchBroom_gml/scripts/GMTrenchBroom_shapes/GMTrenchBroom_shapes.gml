// GMTrenchBroom: from planes to shapes. Cuts the brushes, bends the patches, leaves out faces nobody can see, gives each face its
// place in the light picture and writes the triangles. No functions for games here.

/// @ignore Makes everything from what __trenchbroom_parse read
function __trenchbroom_build(_level, _raw)
{
    var _t = get_timer(), _scale = _level.scale, _options = _level.options, _keep = _options[$ "omitted"] ?? false;
    if (_options[$ "fgd"] != undefined) _level.__classes = trenchbroom_fgd_read(_options.fgd);
    // 1. layers and groups
    var _n = array_length(_raw), _by_id = ds_map_create();
    for (var _i = 0; _i < _n; _i++)
    {
        var _r = _raw[_i];
        _r.classname = trenchbroom_get(_r, "classname", "");
        _r.type = trenchbroom_get(_r, "_tb_type", "");
        if (_r.type == "_tb_layer" || _r.type == "_tb_group")
        {
            var _g = { id: trenchbroom_get(_r, "_tb_id", ""), name: trenchbroom_get(_r, "_tb_name", ""), is_layer: _r.type == "_tb_layer",
                parent: trenchbroom_get(_r, "_tb_group") ?? trenchbroom_get(_r, "_tb_layer"), omitted: trenchbroom_get(_r, "_tb_layer_omit_from_export", "0") == "1" };
            array_push(_level.groups, _g);
            _by_id[? _g.id] = _g;
        }
    }
    // 2. entities, with their brushes as they are in the file
    var _world = -1, _work = [], _pictures = ds_map_create();
    for (var _i = 0; _i < _n; _i++) if (_raw[_i].classname == "worldspawn") { _world = _i; break; }
    var _first = new TrenchBroomEntity(_level, 0);
    _first.classname = "worldspawn";
    if (_world < 0) _level.__warn("there is no worldspawn: the level has no world");
    else
    {
        _first.names = _raw[_world].names;
        _first.values = _raw[_world].values;
        if (trenchbroom_get(_first, "_tb_layer_omit_from_export", "0") == "1" && !_keep) { _raw[_world].brushes = []; _raw[_world].patches = []; }
    }
    array_push(_level.entities, _first);
    for (var _i = 0; _i < _n; _i++)
    {
        var _r = _raw[_i], _layer = "", _group = "", _omitted = false;
        var _up = (_r.type != "") ? trenchbroom_get(_r, "_tb_id") : (trenchbroom_get(_r, "_tb_group") ?? trenchbroom_get(_r, "_tb_layer"));
        for (var _k = 0; _k < 32 && _up != undefined; _k++)
        {
            var _g = _by_id[? _up];
            if (_g == undefined) break;
            if (_g.is_layer) _layer = _g.name;
            else if (_group == "") _group = _g.name;
            if (_g.omitted) _omitted = true;
            _up = _g.parent;
        }
        if (_omitted && !_keep) continue;
        var _entity = _first, _c = _r.classname;
        if (_i != _world && _c != "worldspawn" && _c != "func_group" && _c != "func_detail" && _r.type == "")
        {
            _entity = new TrenchBroomEntity(_level, array_length(_level.entities));
            _entity.classname = _c;
            _entity.names = _r.names;
            _entity.values = _r.values;
            _entity.layer_name = _layer;
            _entity.group_name = _group;
            if (_c == "") _level.__warn($"entity {_i} has no classname");
            array_push(_level.entities, _entity);
        }
        array_push(_work, { raw: _r, entity: _entity, layer_name: _layer, group_name: _group });
    }
    ds_map_destroy(_by_id);
    // 3. the shapes
    for (var _i = 0; _i < array_length(_work); _i++)
    {
        var _j = _work[_i], _b = _j.raw.brushes;
        for (var _k = 0; _k < array_length(_b); _k++)
        {
            var _brush = __trenchbroom_brush(_level, _b[_k], _scale, _pictures);
            if (_brush == undefined) { _level.__warn($"entity {_j.entity.index} ({_j.entity.classname}): brush {_k} has no inside and was left out"); continue; }
            _brush.entity = _j.entity.index;
            _brush.layer_name = _j.layer_name;
            _brush.group_name = _j.group_name;
            array_push(_j.entity.brushes, array_length(_level.brushes));
            array_push(_level.brushes, _brush);
        }
        _b = _j.raw.patches;
        for (var _k = 0; _k < array_length(_b); _k++) __trenchbroom_patch(_level, _j.entity, _b[_k], _pictures);
    }
    ds_map_destroy(_pictures);
    // 4. places and boxes
    for (var _i = 0; _i < array_length(_level.entities); _i++) __trenchbroom_entity_place(_level, _level.entities[_i]);
    _first.solid = true;
    __trenchbroom_bounds(_level);
    _level.timing.shapes = (get_timer() - _t) / 1000;
    // 5. faces nobody can see
    _t = get_timer();
    __trenchbroom_grid(_level);
    if (_options[$ "hide_faces"] ?? true) __trenchbroom_hide(_level);
    _level.timing.hidden = (get_timer() - _t) / 1000;
    // 6. light places and meshes
    _t = get_timer();
    if (_options[$ "light"] ?? true) __trenchbroom_light_places(_level);
    _level.timing.light = (get_timer() - _t) / 1000;
    _t = get_timer();
    __trenchbroom_meshes(_level);
    _level.timing.meshes = (get_timer() - _t) / 1000;
}

/// @ignore The box around everything
function __trenchbroom_bounds(_level)
{
    var _any = false;
    for (var _i = 0; _i < array_length(_level.entities); _i++)
    {
        var _e = _level.entities[_i], _box = array_length(_e.brushes) > 0;
        if (_i == 0 && !_box) continue;
        var _a = _box ? _e.x1 : _e.x, _b = _box ? _e.y1 : _e.y, _c = _box ? _e.z1 : _e.z, _p = _box ? _e.x2 : _e.x, _q = _box ? _e.y2 : _e.y, _r = _box ? _e.z2 : _e.z;
        if (!_any) { _any = true; _level.x1 = _a; _level.y1 = _b; _level.z1 = _c; _level.x2 = _p; _level.y2 = _q; _level.z2 = _r; }
        else
        {
            _level.x1 = min(_level.x1, _a); _level.y1 = min(_level.y1, _b); _level.z1 = min(_level.z1, _c);
            _level.x2 = max(_level.x2, _p); _level.y2 = max(_level.y2, _q); _level.z2 = max(_level.z2, _r);
        }
    }
}

/// @ignore Origin, angles, box
function __trenchbroom_entity_place(_level, _e)
{
    var _n = array_length(_e.brushes), _s = _level.scale;
    for (var _i = 0; _i < _n; _i++)
    {
        var _b = _level.brushes[_e.brushes[_i]];
        if (_i == 0) { _e.x1 = _b.x1; _e.y1 = _b.y1; _e.z1 = _b.z1; _e.x2 = _b.x2; _e.y2 = _b.y2; _e.z2 = _b.z2; }
        else
        {
            _e.x1 = min(_e.x1, _b.x1); _e.y1 = min(_e.y1, _b.y1); _e.z1 = min(_e.z1, _b.z1);
            _e.x2 = max(_e.x2, _b.x2); _e.y2 = max(_e.y2, _b.y2); _e.z2 = max(_e.z2, _b.z2);
        }
    }
    var _o = trenchbroom_get_numbers(_e, "origin");
    if (_o != undefined && array_length(_o) >= 3) { _e.x = _o[0] * _s; _e.y = -_o[1] * _s; _e.z = _o[2] * _s; }
    else if (_n > 0 && _e.index > 0) { _e.x = (_e.x1 + _e.x2) / 2; _e.y = (_e.y1 + _e.y2) / 2; _e.z = (_e.z1 + _e.z2) / 2; }
    // the ways the editor writes a direction. "angles" is pitch yaw roll with pitch down; "mangle" the same, but yaw pitch roll
    // with pitch up for lamps
    var _a = trenchbroom_get_numbers(_e, "angles"), _m = trenchbroom_get_numbers(_e, "mangle"), _lamp = string_pos("light", _e.classname) == 1;
    if (_m != undefined && array_length(_m) >= 3 && !_lamp) _a = _m;
    if (_lamp && _m != undefined && array_length(_m) >= 2) { _e.angle = _m[0]; _e.pitch = _m[1]; _e.roll = array_length(_m) > 2 ? _m[2] : 0; }
    else if (_a != undefined && array_length(_a) >= 3) { _e.pitch = -_a[0]; _e.angle = _a[1]; _e.roll = _a[2]; }
    else
    {
        var _v = trenchbroom_get_real(_e, "angle", 0);
        if (_v == -1) _e.pitch = 90;
        else if (_v == -2) _e.pitch = -90;
        else _e.angle = _v;
    }
    _e.angle = ((_e.angle mod 360) + 360) mod 360;
    _e.solid = string_pos("trigger", _e.classname) != 1 && trenchbroom_get(_e, "_solid", "1") != "0";
    if (_n > 0 && _e.index > 0)
    {
        // brushes painted only with "trigger" make a trigger, whatever its class is called
        var _all = true;
        for (var _i = 0; _i < _n && _all; _i++) if (_level.brushes[_e.brushes[_i]].solid) _all = false;
        if (_all) _e.solid = false;
    }
}

/// @ignore What the name of a texture means. The last part of the name counts: "demo/glass_blue" is glass
function __trenchbroom_material(_level, _name)
{
    var _custom = _level.options[$ "material"], _info = undefined;
    if (_custom != undefined) _info = _custom(_name);
    var _parts = string_split(string_lower(_name), "/"), _last = _parts[array_length(_parts) - 1];
    var _flags = TrenchBroomMaterial.Shown | TrenchBroomMaterial.Solid, _alpha = 1, _f = string_char_at(_last, 1);
    if (_last == "clip" || _last == "skip" || _last == "nodraw" || _last == "caulk" || string_pos("sky", _last) == 1) _flags = TrenchBroomMaterial.Solid;
    else if (_last == "trigger" || _last == "hint" || _last == "hintskip" || _last == "origin") _flags = 0;
    else if (string_pos("water", _last) == 1 || _f == "*") { _flags = TrenchBroomMaterial.Shown | TrenchBroomMaterial.SeeThrough; _alpha = 0.6; }
    else if (string_pos("glass", _last) == 1) { _flags |= TrenchBroomMaterial.SeeThrough; _alpha = 0.35; }
    else if (string_pos("hole_", _last) == 1 || _f == "{") _flags |= TrenchBroomMaterial.Holes;
    var _sprite = -1;
    if (_info != undefined)
    {
        _flags = _info[$ "flags"] ?? _flags;
        _alpha = _info[$ "alpha"] ?? _alpha;
        _sprite = _info[$ "sprite"] ?? -1;
    }
    return { name: _name, flags: real(_flags), alpha: _alpha, sprite: _sprite, own: false, width: 0, height: 0, missing: false, image: 0, __uvs: undefined, __ready: false };
}

/// @ignore Place of a texture in level.textures
function __trenchbroom_texture(_level, _name, _pictures)
{
    var _i = _pictures[? _name];
    if (_i != undefined) return _i;
    var _t = __trenchbroom_material(_level, _name);
    _i = array_length(_level.textures);
    array_push(_level.textures, _t);
    _pictures[? _name] = _i;
    __trenchbroom_texture_find(_level, _t);
    return _i;
}

/// @ignore A brush from its faces: cuts the side of each plane with all the other planes. undefined when nothing is left inside
function __trenchbroom_brush(_level, _raw, _scale, _pictures)
{
    static _pd = [];
    var _n = array_length(_raw), _faces = [], _planes = [];
    if (_n < 4 || _n > 1024) return undefined;
    var _x1 = 1000000, _y1 = 1000000, _z1 = 1000000, _x2 = -1000000, _y2 = -1000000, _z2 = -1000000;
    var _solid = false, _opaque = true;
    for (var _i = 0; _i < _n; _i++)
    {
        var _f = _raw[_i], _nx = _f[0], _ny = _f[1], _nz = _f[2], _d = _f[3];
        // a big square on the plane
        var _ax = -_ny, _ay = _nx, _az = 0;
        if (abs(_nz) > 0.7) { _ax = _nz; _ay = 0; _az = -_nx; }
        var _l = __TRENCHBROOM_FAR / sqrt(_ax * _ax + _ay * _ay + _az * _az);
        _ax *= _l;
        _ay *= _l;
        _az *= _l;
        var _bx = _ny * _az - _nz * _ay, _by = _nz * _ax - _nx * _az, _bz = _nx * _ay - _ny * _ax, _cx = _nx * _d, _cy = _ny * _d, _cz = _nz * _d;
        var _p = [_cx - _ax - _bx, _cy - _ay - _by, _cz - _az - _bz, _cx + _ax - _bx, _cy + _ay - _by, _cz + _az - _bz,
            _cx + _ax + _bx, _cy + _ay + _by, _cz + _az + _bz, _cx - _ax + _bx, _cy - _ay + _by, _cz - _az + _bz];
        var _count = 12;
        for (var _j = 0; _j < _n && _count > 0; _j++)
        {
            if (_j == _i) continue;
            var _o = _raw[_j], _ox = _o[0], _oy = _o[1], _oz = _o[2], _od = _o[3], _out = false, _in = false, _m = 0;
            for (var _k = 0; _k < _count; _k += 3)
            {
                var _s = _p[_k] * _ox + _p[_k + 1] * _oy + _p[_k + 2] * _oz - _od;
                _pd[_m] = _s;
                _m++;
                if (_s > 0.002) _out = true;
                else if (_s < -0.002) _in = true;
            }
            if (!_out)
            {
                // all of it lies in the other plane: the same plane twice (the first one stays), or a brush without an inside
                if (!_in && (_j < _i || _nx * _ox + _ny * _oy + _nz * _oz < 0)) _count = 0;
                continue;
            }
            if (!_in) { _count = 0; break; }
            var _q = [], _last = _count - 3, _before = _pd[_last div 3], _lx = _p[_last], _ly = _p[_last + 1], _lz = _p[_last + 2];
            for (var _k = 0; _k < _count; _k += 3)
            {
                var _s = _pd[_k div 3], _x = _p[_k], _y = _p[_k + 1], _z = _p[_k + 2];
                if ((_before > 0.002 && _s < -0.002) || (_before < -0.002 && _s > 0.002))
                {
                    var _part = _before / (_before - _s);
                    array_push(_q, _lx + (_x - _lx) * _part, _ly + (_y - _ly) * _part, _lz + (_z - _lz) * _part);
                }
                if (_s <= 0.002) array_push(_q, _x, _y, _z);
                _before = _s;
                _lx = _x;
                _ly = _y;
                _lz = _z;
            }
            _p = _q;
            _count = array_length(_p);
        }
        if (_count < 9) continue;
        // whole numbers where the editor meant them, no point twice, then the game's size
        var _points = [], _m = 0, _qx = 9999999, _qy = 0, _qz = 0;
        for (var _k = 0; _k < _count; _k += 3)
        {
            var _x = _p[_k], _y = _p[_k + 1], _z = _p[_k + 2], _w = round(_x);
            if (abs(_x - _w) < 0.003) _x = _w;
            _w = round(_y);
            if (abs(_y - _w) < 0.003) _y = _w;
            _w = round(_z);
            if (abs(_z - _w) < 0.003) _z = _w;
            if (abs(_x - _qx) < 0.01 && abs(_y - _qy) < 0.01 && abs(_z - _qz) < 0.01) continue;
            if (abs(_x) > 65536 || abs(_y) > 65536 || abs(_z) > 65536) return undefined; // the brush is open
            _qx = _x;
            _qy = _y;
            _qz = _z;
            _x1 = min(_x1, _x); _y1 = min(_y1, _y); _z1 = min(_z1, _z);
            _x2 = max(_x2, _x); _y2 = max(_y2, _y); _z2 = max(_z2, _z);
            array_push(_points, _x * _scale, _y * _scale, _z * _scale);
            _m += 3;
        }
        var _tiny = 0.01 * _scale;
        if (_m >= 6 && abs(_points[0] - _points[_m - 3]) < _tiny && abs(_points[1] - _points[_m - 2]) < _tiny && abs(_points[2] - _points[_m - 1]) < _tiny) { _m -= 3; array_resize(_points, _m); }
        if (_m < 9) continue;
        var _t = __trenchbroom_texture(_level, _f[12], _pictures), _flags = _level.textures[_t].flags;
        if ((_flags & TrenchBroomMaterial.Solid) != 0) _solid = true;
        if ((_flags & TrenchBroomMaterial.Shown) == 0 || (_flags & (TrenchBroomMaterial.SeeThrough | TrenchBroomMaterial.Holes)) != 0) _opaque = false;
        array_push(_faces, { texture: _t, points: _points, nx: _nx, ny: _ny, nz: _nz, shown: (_flags & TrenchBroomMaterial.Shown) != 0, hidden: false,
            u: [_f[4] / _scale, _f[5] / _scale, _f[6] / _scale, _f[7], _f[8] / _scale, _f[9] / _scale, _f[10] / _scale, _f[11]], contents: _f[13], surface: _f[14], value: _f[15], place: undefined });
        array_push(_planes, _nx, _ny, _nz, _d * _scale);
    }
    if (array_length(_faces) < 4 || !(_x2 - _x1 > 0.01 && _y2 - _y1 > 0.01 && _z2 - _z1 > 0.01)) return undefined;
    return { entity: 0, planes: _planes, faces: _faces, x1: _x1 * _scale, y1: _y1 * _scale, z1: _z1 * _scale, x2: _x2 * _scale, y2: _y2 * _scale, z2: _z2 * _scale,
        solid: _solid, opaque: _opaque, stamp: 0, layer_name: "", group_name: "", patch: false };
}

/// @ignore A curved patch: squares of 3 x 3 control points, bent
function __trenchbroom_patch(_level, _entity, _raw, _pictures)
{
    var _s = _level.scale, _w = _raw.width, _h = _raw.height, _p = _raw.points, _steps = _level.options[$ "patch_steps"] ?? 0;
    var _t = __trenchbroom_texture(_level, _raw.name, _pictures), _flags = _level.textures[_t].flags;
    var _su = _steps, _sv = _steps;
    if (_raw.steps != undefined) { _su = _raw.steps[0]; _sv = _raw.steps[1]; }
    if (_su < 1 || _sv < 1)
    {
        // more steps where it bends more: how far the middle points are from a straight line
        var _bend_u = 0, _bend_v = 0;
        for (var _x = 0; _x < _w; _x++) for (var _y = 0; _y < _h; _y++)
        {
            var _i = (_x * _h + _y) * 5;
            if (_x mod 2 == 1)
            {
                var _a = _i - _h * 5, _b = _i + _h * 5;
                _bend_u = max(_bend_u, point_distance_3d(_p[_i] * 2, _p[_i + 1] * 2, _p[_i + 2] * 2, _p[_a] + _p[_b], _p[_a + 1] + _p[_b + 1], _p[_a + 2] + _p[_b + 2]));
            }
            if (_y mod 2 == 1)
            {
                var _a = _i - 5, _b = _i + 5;
                _bend_v = max(_bend_v, point_distance_3d(_p[_i] * 2, _p[_i + 1] * 2, _p[_i + 2] * 2, _p[_a] + _p[_b], _p[_a + 1] + _p[_b + 1], _p[_a + 2] + _p[_b + 2]));
            }
        }
        _su = clamp(ceil(sqrt(_bend_u) * 0.6), 1, 16);
        _sv = clamp(ceil(sqrt(_bend_v) * 0.6), 1, 16);
    }
    _su = clamp(floor(_su), 1, 32);
    _sv = clamp(floor(_sv), 1, 32);
    var _cols = (_w div 2) * _su + 1, _rows = (_h div 2) * _sv + 1, _grid = [];
    for (var _c = 0; _c < _cols; _c++)
    {
        var _cu = min(_c div _su, _w div 2 - 1), _fu = (_c - _cu * _su) / _su, _u0 = (1 - _fu) * (1 - _fu), _u1 = 2 * _fu * (1 - _fu), _u2 = _fu * _fu;
        for (var _r = 0; _r < _rows; _r++)
        {
            var _cv = min(_r div _sv, _h div 2 - 1), _fv = (_r - _cv * _sv) / _sv, _wv = [(1 - _fv) * (1 - _fv), 2 * _fv * (1 - _fv), _fv * _fv], _v = [0, 0, 0, 0, 0];
            for (var _k = 0; _k < 3; _k++)
            {
                var _i0 = ((_cu * 2) * _h + _cv * 2 + _k) * 5, _i1 = _i0 + _h * 5, _i2 = _i1 + _h * 5;
                for (var _m = 0; _m < 5; _m++) _v[_m] += (_p[_i0 + _m] * _u0 + _p[_i1 + _m] * _u1 + _p[_i2 + _m] * _u2) * _wv[_k];
            }
            array_push(_grid, [_v[0] * _s, -_v[1] * _s, _v[2] * _s, _v[3], _v[4], 0, 0, 1]);
        }
    }
    // smooth normals from the neighbours. The front is the side that the editor calls the front
    for (var _c = 0; _c < _cols; _c++) for (var _r = 0; _r < _rows; _r++)
    {
        var _a = _grid[max(0, _c - 1) * _rows + _r], _b = _grid[min(_cols - 1, _c + 1) * _rows + _r], _d = _grid[_c * _rows + max(0, _r - 1)], _e = _grid[_c * _rows + min(_rows - 1, _r + 1)];
        var _ux = _b[0] - _a[0], _uy = _b[1] - _a[1], _uz = _b[2] - _a[2], _vx = _e[0] - _d[0], _vy = _e[1] - _d[1], _vz = _e[2] - _d[2];
        var _nx = _uz * _vy - _uy * _vz, _ny = _ux * _vz - _uz * _vx, _nz = _uy * _vx - _ux * _vy, _l = sqrt(_nx * _nx + _ny * _ny + _nz * _nz), _g = _grid[_c * _rows + _r];
        if (_l > 0.0000001) { _g[5] = _nx / _l; _g[6] = _ny / _l; _g[7] = _nz / _l; }
    }
    array_push(_level.patches, { entity: _entity.index, texture: _t, columns: _cols, rows: _rows, grid: _grid, place: undefined, shown: (_flags & TrenchBroomMaterial.Shown) != 0 });
    // to bump into: each triangle with a thin body behind it
    var _solid = (_flags & TrenchBroomMaterial.Solid) != 0;
    for (var _c = 0; _c < _cols - 1; _c++) for (var _r = 0; _r < _rows - 1; _r++)
    {
        var _a = _grid[_c * _rows + _r], _b = _grid[(_c + 1) * _rows + _r], _d = _grid[(_c + 1) * _rows + _r + 1], _e = _grid[_c * _rows + _r + 1];
        __trenchbroom_wedge(_level, _entity, _a, _d, _b, _solid, _t);
        __trenchbroom_wedge(_level, _entity, _a, _e, _d, _solid, _t);
    }
}

/// @ignore A triangle with a body of 2 units behind it, as a brush that isn't drawn
function __trenchbroom_wedge(_level, _entity, _a, _b, _c, _solid, _texture)
{
    var _ux = _b[0] - _a[0], _uy = _b[1] - _a[1], _uz = _b[2] - _a[2], _vx = _c[0] - _a[0], _vy = _c[1] - _a[1], _vz = _c[2] - _a[2];
    var _nx = _uy * _vz - _uz * _vy, _ny = _uz * _vx - _ux * _vz, _nz = _ux * _vy - _uy * _vx, _l = sqrt(_nx * _nx + _ny * _ny + _nz * _nz);
    if (!(_l / (_level.scale * _level.scale) > 0.001)) return;
    _nx /= _l;
    _ny /= _l;
    _nz /= _l;
    var _deep = 2 * _level.scale, _p = [_a, _b, _c], _planes = [], _faces = [], _top = [], _low = [];
    for (var _i = 0; _i < 3; _i++)
    {
        var _q = _p[_i], _w = _p[2 - _i];
        array_push(_top, _q[0], _q[1], _q[2]);
        array_push(_low, _w[0] - _nx * _deep, _w[1] - _ny * _deep, _w[2] - _nz * _deep);
    }
    var _x1 = _top[0], _y1 = _top[1], _z1 = _top[2], _x2 = _x1, _y2 = _y1, _z2 = _z1;
    for (var _i = 0; _i < 9; _i += 3)
    {
        _x1 = min(_x1, _top[_i], _low[_i]); _y1 = min(_y1, _top[_i + 1], _low[_i + 1]); _z1 = min(_z1, _top[_i + 2], _low[_i + 2]);
        _x2 = max(_x2, _top[_i], _low[_i]); _y2 = max(_y2, _top[_i + 1], _low[_i + 1]); _z2 = max(_z2, _top[_i + 2], _low[_i + 2]);
    }
    __trenchbroom_wedge_face(_planes, _faces, _top, _nx, _ny, _nz, _texture);
    __trenchbroom_wedge_face(_planes, _faces, _low, -_nx, -_ny, -_nz, _texture);
    for (var _i = 0; _i < 3; _i++)
    {
        var _q = _p[_i], _w = _p[(_i + 1) mod 3], _ex = _w[0] - _q[0], _ey = _w[1] - _q[1], _ez = _w[2] - _q[2], _el = sqrt(_ex * _ex + _ey * _ey + _ez * _ez);
        if (!(_el / _level.scale > 0.001)) return;
        var _sx = (_ey * _nz - _ez * _ny) / _el, _sy = (_ez * _nx - _ex * _nz) / _el, _sz = (_ex * _ny - _ey * _nx) / _el;
        __trenchbroom_wedge_face(_planes, _faces, [_q[0], _q[1], _q[2], _q[0] - _nx * _deep, _q[1] - _ny * _deep, _q[2] - _nz * _deep,
            _w[0] - _nx * _deep, _w[1] - _ny * _deep, _w[2] - _nz * _deep, _w[0], _w[1], _w[2]], _sx, _sy, _sz, _texture);
    }
    array_push(_entity.brushes, array_length(_level.brushes));
    array_push(_level.brushes, { entity: _entity.index, planes: _planes, faces: _faces, x1: _x1, y1: _y1, z1: _z1, x2: _x2, y2: _y2, z2: _z2, solid: _solid, opaque: false, stamp: 0, layer_name: "", group_name: "", patch: true });
}

/// @ignore
function __trenchbroom_wedge_face(_planes, _faces, _points, _nx, _ny, _nz, _texture)
{
    array_push(_planes, _nx, _ny, _nz, _nx * _points[0] + _ny * _points[1] + _nz * _points[2]);
    array_push(_faces, { texture: _texture, points: _points, nx: _nx, ny: _ny, nz: _nz, shown: false, hidden: false, u: undefined, contents: 0, surface: 0, value: 0, place: undefined });
}

/// @ignore Cuts a flat shape with a plane into the part outside (in front) and the part inside: [outside, inside], undefined for nothing
function __trenchbroom_split(_p, _nx, _ny, _nz, _d, _e)
{
    var _n = array_length(_p), _a = false, _b = false, _dist = [];
    for (var _i = 0; _i < _n; _i += 3)
    {
        var _s = _p[_i] * _nx + _p[_i + 1] * _ny + _p[_i + 2] * _nz - _d;
        array_push(_dist, _s);
        if (_s > _e) _a = true;
        else if (_s < -_e) _b = true;
    }
    if (!_a) return [undefined, _p];
    if (!_b) return [_p, undefined];
    var _in = [], _out = [];
    for (var _i = 0; _i < _n; _i += 3)
    {
        var _s = _dist[_i div 3], _k = (_i + 3) mod _n, _t = _dist[_k div 3], _x = _p[_i], _y = _p[_i + 1], _z = _p[_i + 2];
        if (_s >= -_e) array_push(_out, _x, _y, _z);
        if (_s <= _e) array_push(_in, _x, _y, _z);
        if ((_s > _e && _t < -_e) || (_s < -_e && _t > _e))
        {
            var _part = _s / (_s - _t);
            _x += (_p[_k] - _x) * _part;
            _y += (_p[_k + 1] - _y) * _part;
            _z += (_p[_k + 2] - _z) * _part;
            array_push(_out, _x, _y, _z);
            array_push(_in, _x, _y, _z);
        }
    }
    return [_out, _in];
}

/// @ignore Takes away the faces that other solid brushes of the world cover completely. A face that is only partly covered stays whole
function __trenchbroom_hide(_level)
{
    var _world = _level.entities[0], _near = [], _s = _level.scale, _front = 0.05 * _s, _e = 0.01 * _s;
    for (var _i = 0; _i < array_length(_world.brushes); _i++)
    {
        var _b = _level.brushes[_world.brushes[_i]];
        if (_b.patch) continue;
        // all the brushes that touch this one, once
        var _m = __trenchbroom_near(_level, _b.x1 - _front, _b.y1 - _front, _b.z1 - _front, _b.x2 + _front, _b.y2 + _front, _b.z2 + _front, _near);
        if (_m < 2) continue;
        for (var _f = 0; _f < array_length(_b.faces); _f++)
        {
            var _face = _b.faces[_f];
            if (!_face.shown) continue;
            var _p = _face.points, _n = array_length(_p), _x1 = _p[0], _y1 = _p[1], _z1 = _p[2], _x2 = _x1, _y2 = _y1, _z2 = _z1;
            for (var _k = 3; _k < _n; _k += 3)
            {
                _x1 = min(_x1, _p[_k]); _x2 = max(_x2, _p[_k]);
                _y1 = min(_y1, _p[_k + 1]); _y2 = max(_y2, _p[_k + 1]);
                _z1 = min(_z1, _p[_k + 2]); _z2 = max(_z2, _p[_k + 2]);
            }
            // the face, moved a hair to the front: what is inside another brush there can't be seen
            var _nx = _face.nx, _ny = _face.ny, _nz = _face.nz, _rest = undefined;
            _x1 += _nx * _front + _e; _x2 += _nx * _front - _e;
            _y1 += _ny * _front + _e; _y2 += _ny * _front - _e;
            _z1 += _nz * _front + _e; _z2 += _nz * _front - _e;
            for (var _j = 0; _j < _m; _j++)
            {
                var _o = _near[_j];
                if (_o == _b || !_o.opaque || _o.x1 > _x2 || _o.x2 < _x1 || _o.y1 > _y2 || _o.y2 < _y1 || _o.z1 > _z2 || _o.z2 < _z1) continue;
                // most are quick: all of it behind every side of the other brush, or all of it in front of one side
                var _planes = _o.planes, _q = array_length(_planes), _all = true, _none = false;
                for (var _k = 0; _k < _q && !_none; _k += 4)
                {
                    var _px = _planes[_k], _py = _planes[_k + 1], _pz = _planes[_k + 2], _pd = _planes[_k + 3] - (_nx * _px + _ny * _py + _nz * _pz) * _front;
                    var _above = false, _below = false;
                    for (var _r = 0; _r < _n; _r += 3)
                    {
                        var _far = _p[_r] * _px + _p[_r + 1] * _py + _p[_r + 2] * _pz - _pd;
                        if (_far > _e) _above = true;
                        else if (_far < -_e) _below = true;
                    }
                    if (_above) { _all = false; _none = !_below; }
                }
                if (_none) continue;
                if (_all) { _face.hidden = true; break; }
                if (_rest == undefined)
                {
                    var _c = array_create(_n, 0);
                    for (var _k = 0; _k < _n; _k += 3) { _c[_k] = _p[_k] + _nx * _front; _c[_k + 1] = _p[_k + 1] + _ny * _front; _c[_k + 2] = _p[_k + 2] + _nz * _front; }
                    _rest = [_c];
                }
                var _left = [];
                for (var _r = 0; _r < array_length(_rest); _r++)
                {
                    var _inside = _rest[_r], _parts = [];
                    for (var _k = 0; _k < _q && _inside != undefined; _k += 4)
                    {
                        var _cut = __trenchbroom_split(_inside, _planes[_k], _planes[_k + 1], _planes[_k + 2], _planes[_k + 3], _e);
                        if (_cut[0] != undefined) array_push(_parts, _cut[0]);
                        _inside = _cut[1];
                    }
                    if (_inside == undefined) array_push(_left, _rest[_r]);
                    else for (var _k = 0; _k < array_length(_parts); _k++) array_push(_left, _parts[_k]);
                }
                _rest = _left;
                var _pieces = array_length(_rest);
                if (_pieces == 0) { _face.hidden = true; break; }
                if (_pieces > 48) break;
            }
        }
    }
}

/// @ignore Gives each shown face its place in the light picture
function __trenchbroom_light_places(_level)
{
    var _unit = max(1, _level.options[$ "light_size"] ?? 16) * _level.scale, _most = clamp(_level.options[$ "light_max"] ?? 2048, 64, 8192);
    var _faces = [], _b = _level.brushes;
    for (var _i = 0; _i < array_length(_b); _i++)
    {
        if (_b[_i].patch) continue;
        for (var _k = 0; _k < array_length(_b[_i].faces); _k++)
        {
            var _f = _b[_i].faces[_k];
            if (_f.shown && !_f.hidden) array_push(_faces, _f);
        }
    }
    if (array_length(_faces) == 0 && array_length(_level.patches) == 0) return;
    for (var _try = 0; _try < 14; _try++)
    {
        // rows of equal height, the tallest first
        var _rows = array_create(520, undefined), _area = 0, _widest = 0;
        for (var _i = 0; _i < array_length(_faces); _i++)
        {
            var _f = _faces[_i], _p = _f.points, _n = array_length(_p), _ax = abs(_f.nx), _ay = abs(_f.ny), _az = abs(_f.nz), _a = 0, _c = 1;
            if (_ax > _ay && _ax > _az) { _a = 1; _c = 2; } else if (_ay > _az) _c = 2;
            var _u1 = _p[_a], _v1 = _p[_c], _u2 = _u1, _v2 = _v1;
            for (var _k = 3; _k < _n; _k += 3) { _u1 = min(_u1, _p[_k + _a]); _u2 = max(_u2, _p[_k + _a]); _v1 = min(_v1, _p[_k + _c]); _v2 = max(_v2, _p[_k + _c]); }
            var _l = _unit;
            while (max(_u2 - _u1, _v2 - _v1) / _l > min(500, _most - 8)) _l *= 2;
            // pixels lie on whole places of the world, so that neighbouring faces have the same ones; a little room for rounding
            var _u = floor(_u1 / _l + 0.001), _v = floor(_v1 / _l + 0.001), _w = ceil(_u2 / _l - 0.001) - _u + 3, _h = ceil(_v2 / _l - 0.001) - _v + 3;
            _f.place = [0, 0, _w, _h, _a, _c, _l, _u, _v];
            _area += _w * _h;
            _widest = max(_widest, _w, _h);
            if (_rows[_h] == undefined) _rows[_h] = [_f]; else array_push(_rows[_h], _f);
        }
        for (var _i = 0; _i < array_length(_level.patches); _i++)
        {
            var _f = _level.patches[_i], _g = _f.grid, _wide = 0, _high = 0;
            if (!_f.shown) continue;
            for (var _c = 0; _c < _f.columns - 1; _c++) { var _a = _g[_c * _f.rows], _e = _g[(_c + 1) * _f.rows]; _wide += point_distance_3d(_a[0], _a[1], _a[2], _e[0], _e[1], _e[2]); }
            for (var _r = 0; _r < _f.rows - 1; _r++) { var _a = _g[_r], _e = _g[_r + 1]; _high += point_distance_3d(_a[0], _a[1], _a[2], _e[0], _e[1], _e[2]); }
            var _w = clamp(ceil(_wide / _unit) + 1, 2, min(250, _most - 8)) + 2, _h = clamp(ceil(_high / _unit) + 1, 2, min(250, _most - 8)) + 2;
            _f.place = [0, 0, _w, _h];
            _area += _w * _h;
            _widest = max(_widest, _w, _h);
            if (_rows[_h] == undefined) _rows[_h] = [_f]; else array_push(_rows[_h], _f);
        }
        var _size = 64, _done = false;
        while ((_size * _size < _area * 1.02 || _size < _widest) && _size < _most) _size *= 2;
        while (_size <= _most)
        {
            var _x = 0, _y = 0, _tall = 0;
            _done = true;
            for (var _h = 519; _h >= 1 && _done; _h--)
            {
                var _row = _rows[_h];
                if (_row == undefined) continue;
                for (var _i = 0; _i < array_length(_row); _i++)
                {
                    var _r = _row[_i].place;
                    if (_x + _r[2] > _size) { _x = 0; _y += _tall; _tall = 0; }
                    if (_tall == 0) _tall = _h;
                    if (_r[2] > _size || _y + _h > _size) { _done = false; break; }
                    _r[0] = _x;
                    _r[1] = _y;
                    _x += _r[2];
                }
            }
            if (_done) break;
            _size *= 2;
        }
        if (_done) { _level.light_size = _size; _level.light_unit = _unit; return; }
        _unit *= 1.5;
    }
    _level.__warn("the level is too large for its light picture: raise the option light_max or light_size");
    for (var _i = 0; _i < array_length(_faces); _i++) _faces[_i].place = undefined;
    for (var _i = 0; _i < array_length(_level.patches); _i++) _level.patches[_i].place = undefined;
}

/// @ignore Writes the triangles of all shown faces, one mesh for each entity and texture, and what baking needs
function __trenchbroom_meshes(_level)
{
    var _size = max(1, _level.light_size), _bake = -1, _casters = -1, _lit = _level.light_size > 0, _stats = _level.stats, _n = array_length(_level.textures);
    if (_lit)
    {
        _bake = buffer_create(65536, buffer_grow, 1);
        _casters = buffer_create(65536, buffer_grow, 1);
    }
    for (var _i = 0; _i < array_length(_level.entities); _i++)
    {
        var _e = _level.entities[_i], _buffers = array_create(_n, -1), _shadow = _i == 0 || trenchbroom_get(_e, "_shadow", "0") == "1";
        if (array_length(_e.brushes) == 0) continue;
        for (var _k = 0; _k < array_length(_e.brushes); _k++)
        {
            var _b = _level.brushes[_e.brushes[_k]];
            if (_b.patch) continue;
            _stats.brushes++;
            for (var _f = 0; _f < array_length(_b.faces); _f++)
            {
                var _face = _b.faces[_f];
                _stats.faces++;
                if (!_face.shown) continue;
                if (_face.hidden) { _stats.hidden++; continue; }
                _stats.shown++;
                var _t = _level.textures[_face.texture], _p = _face.points, _count = array_length(_p), _u = _face.u, _nx = _face.nx, _ny = _face.ny, _nz = _face.nz;
                var _out = _buffers[_face.texture], _w = _t.width, _h = _t.height, _place = _face.place;
                if (_out == -1) { _out = buffer_create(4096, buffer_grow, 1); _buffers[_face.texture] = _out; }
                var _ux = _u[0] / _w, _uy = _u[1] / _w, _uz = _u[2] / _w, _uo = _u[3] / _w, _vx = _u[4] / _h, _vy = _u[5] / _h, _vz = _u[6] / _h, _vo = _u[7] / _h;
                // whole pictures off again: small numbers are more exact on phones
                _uo -= floor(_p[0] * _ux + _p[1] * _uy + _p[2] * _uz + _uo + 0.0001);
                _vo -= floor(_p[0] * _vx + _p[1] * _vy + _p[2] * _vz + _vo + 0.0001);
                var _a = 0, _c = 1, _m = 0, _o = 0, _q = 0;
                if (_place != undefined) { _a = _place[4]; _c = _place[5]; _m = 1 / (_place[6] * _size); _o = (_place[0] + 1.5 - _place[7]) / _size; _q = (_place[1] + 1.5 - _place[8]) / _size; }
                for (var _j = 3; _j < _count - 3; _j += 3) for (var _z = 0; _z < 3; _z++)
                {
                    var _g = _z == 0 ? 0 : (_z == 1 ? _j : _j + 3), _px = _p[_g], _py = _p[_g + 1], _pz = _p[_g + 2];
                    buffer_write(_out, buffer_f32, _px);
                    buffer_write(_out, buffer_f32, _py);
                    buffer_write(_out, buffer_f32, _pz);
                    buffer_write(_out, buffer_f32, _nx);
                    buffer_write(_out, buffer_f32, _ny);
                    buffer_write(_out, buffer_f32, _nz);
                    buffer_write(_out, buffer_u32, 0xFFFFFFFF);
                    buffer_write(_out, buffer_f32, _px * _ux + _py * _uy + _pz * _uz + _uo);
                    buffer_write(_out, buffer_f32, _px * _vx + _py * _vy + _pz * _vz + _vo);
                    buffer_write(_out, buffer_f32, _p[_g + _a] * _m + _o);
                    buffer_write(_out, buffer_f32, _p[_g + _c] * _m + _q);
                }
                if (_place == undefined) continue;
                __trenchbroom_bake_face(_bake, _face, _level.scale);
                if (_shadow && (_t.flags & (TrenchBroomMaterial.SeeThrough | TrenchBroomMaterial.Holes)) == 0) __trenchbroom_cast_face(_casters, _p);
            }
        }
        __trenchbroom_mesh_add(_level, _e, _buffers, false);
        // curved patches are seen from both sides
        _buffers = array_create(_n, -1);
        for (var _k = 0; _k < array_length(_level.patches); _k++)
        {
            var _patch = _level.patches[_k];
            if (_patch.entity != _i || !_patch.shown) continue;
            if (_buffers[_patch.texture] == -1) _buffers[_patch.texture] = buffer_create(4096, buffer_grow, 1);
            __trenchbroom_patch_write(_buffers[_patch.texture], _patch, _size, _bake, _shadow ? _casters : -1);
        }
        __trenchbroom_mesh_add(_level, _e, _buffers, true);
    }
    if (!_lit) return;
    _level.__bake_buffer = __trenchbroom_trim(_bake);
    _level.__casters_buffer = __trenchbroom_trim(_casters);
}

/// @ignore Cuts a buffer that grew to its written part. -1 when nothing was written. (No copy: in a browser buffer_copy ignores the size)
function __trenchbroom_trim(_buffer)
{
    var _n = buffer_tell(_buffer);
    if (_n == 0) { buffer_delete(_buffer); return -1; }
    buffer_resize(_buffer, _n);
    return _buffer;
}

/// @ignore
function __trenchbroom_mesh_add(_level, _entity, _buffers, _double)
{
    for (var _k = 0; _k < array_length(_buffers); _k++)
    {
        if (_buffers[_k] == -1) continue;
        var _b = __trenchbroom_trim(_buffers[_k]);
        if (_b == -1) continue;
        var _count = buffer_get_size(_b) div __TRENCHBROOM_STRIDE;
        _level.stats.triangles += _count div 3;
        array_push(_entity.meshes, { texture: _k, vertices: -1, buffer: _b, offset: 0, count: _count, double_sided: _double });
    }
}

/// @ignore The face in the light picture: the face itself, and a border around it that repeats its edge, because
/// the graphics card mixes neighbouring pixels
function __trenchbroom_bake_face(_out, _face, _scale)
{
    static _u = [];
    static _v = [];
    static _x = [];
    static _y = [];
    static _z = [];
    static _eu = [];
    static _ev = [];
    var _p = _face.points, _n = array_length(_p) div 3, _r = _face.place, _a = _r[4], _c = _r[5], _l = _r[6], _mx = 0, _my = 0, _mz = 0, _mu = 0, _mv = 0;
    if (_n == 4 && max(abs(_face.nx), abs(_face.ny), abs(_face.nz)) > 0.99997)
    {
        // most sides are rectangles along the axes: two triangles over the whole place, and the shader keeps the border at the edge
        var _x1 = min(_p[0], _p[3], _p[6]), _y1 = min(_p[1], _p[4], _p[7]), _z1 = min(_p[2], _p[5], _p[8]), _x2 = max(_p[0], _p[3], _p[6]), _y2 = max(_p[1], _p[4], _p[7]), _z2 = max(_p[2], _p[5], _p[8]), _square = true;
        for (var _i = 0; _i < 12; _i += 3)
            if ((_p[_i] != _x1 && _p[_i] != _x2) || (_p[_i + 1] != _y1 && _p[_i + 1] != _y2) || (_p[_i + 2] != _z1 && _p[_i + 2] != _z2)) _square = false;
        if (_square)
        {
            static _corner = [0, 0, 1, 1, 1, 0, 0, 0, 0, 1, 1, 1];
            var _w = [_p[0], _p[1], _p[2]], _ix = min(_scale, (_x2 - _x1) * 0.3), _iy = min(_scale, (_y2 - _y1) * 0.3), _iz = min(_scale, (_z2 - _z1) * 0.3);
            for (var _i = 0; _i < 12; _i += 2)
            {
                var _pu = _corner[_i] * _r[2], _pv = _corner[_i + 1] * _r[3];
                _w[_a] = (_pu - 1.5 + _r[7]) * _l;
                _w[_c] = (_pv - 1.5 + _r[8]) * _l;
                buffer_write(_out, buffer_f32, _r[0] + _pu);
                buffer_write(_out, buffer_f32, _r[1] + _pv);
                buffer_write(_out, buffer_f32, 0);
                buffer_write(_out, buffer_f32, _face.nx);
                buffer_write(_out, buffer_f32, _face.ny);
                buffer_write(_out, buffer_f32, _face.nz);
                buffer_write(_out, buffer_f32, _w[0]);
                buffer_write(_out, buffer_f32, _w[1]);
                buffer_write(_out, buffer_f32, _w[2]);
                buffer_write(_out, buffer_f32, _x1 + _ix);
                buffer_write(_out, buffer_f32, _y1 + _iy);
                buffer_write(_out, buffer_f32, _z1 + _iz);
                buffer_write(_out, buffer_f32, _x2 - _ix);
                buffer_write(_out, buffer_f32, _y2 - _iy);
                buffer_write(_out, buffer_f32, _z2 - _iz);
            }
            return;
        }
    }
    for (var _i = 0; _i < _n; _i++)
    {
        _mx += _p[_i * 3] / _n;
        _my += _p[_i * 3 + 1] / _n;
        _mz += _p[_i * 3 + 2] / _n;
    }
    for (var _i = 0; _i < _n; _i++)
    {
        // a little towards the middle: a place exactly in a corner of the room is both in the light and behind the wall
        var _k = _i * 3, _dx = _mx - _p[_k], _dy = _my - _p[_k + 1], _dz = _mz - _p[_k + 2], _in = min(0.3, _scale / max(0.0001, sqrt(_dx * _dx + _dy * _dy + _dz * _dz)));
        _u[_i] = _p[_k + _a] / _l - _r[7] + _r[0] + 1.5;
        _v[_i] = _p[_k + _c] / _l - _r[8] + _r[1] + 1.5;
        _mu += _u[_i] / _n;
        _mv += _v[_i] / _n;
        _x[_i] = _p[_k] + _dx * _in;
        _y[_i] = _p[_k + 1] + _dy * _in;
        _z[_i] = _p[_k + 2] + _dz * _in;
    }
    for (var _i = 0; _i < _n; _i++)
    {
        // the way out of each edge
        var _k = (_i + 1) mod _n, _du = _v[_k] - _v[_i], _dv = _u[_i] - _u[_k], _q = sqrt(_du * _du + _dv * _dv);
        _eu[_i] = 0;
        _ev[_i] = 0;
        if (_q < 0.0001) continue;
        if (_du * (_u[_i] - _mu) + _dv * (_v[_i] - _mv) < 0) _q = -_q;
        _eu[_i] = _du / _q * 1.5;
        _ev[_i] = _dv / _q * 1.5;
    }
    for (var _i = 1; _i < _n - 1; _i++)
    {
        __trenchbroom_bake_corner(_out, _u[0], _v[0], _face, _x[0], _y[0], _z[0]);
        __trenchbroom_bake_corner(_out, _u[_i], _v[_i], _face, _x[_i], _y[_i], _z[_i]);
        __trenchbroom_bake_corner(_out, _u[_i + 1], _v[_i + 1], _face, _x[_i + 1], _y[_i + 1], _z[_i + 1]);
    }
    var _u1 = _r[0], _v1 = _r[1], _u2 = _r[0] + _r[2], _v2 = _r[1] + _r[3];
    for (var _i = 0; _i < _n; _i++)
    {
        var _k = (_i + 1) mod _n, _au = clamp(_u[_i] + _eu[_i], _u1, _u2), _av = clamp(_v[_i] + _ev[_i], _v1, _v2), _bu = clamp(_u[_k] + _eu[_i], _u1, _u2), _bv = clamp(_v[_k] + _ev[_i], _v1, _v2);
        __trenchbroom_bake_corner(_out, _u[_i], _v[_i], _face, _x[_i], _y[_i], _z[_i]);
        __trenchbroom_bake_corner(_out, _u[_k], _v[_k], _face, _x[_k], _y[_k], _z[_k]);
        __trenchbroom_bake_corner(_out, _bu, _bv, _face, _x[_k], _y[_k], _z[_k]);
        __trenchbroom_bake_corner(_out, _u[_i], _v[_i], _face, _x[_i], _y[_i], _z[_i]);
        __trenchbroom_bake_corner(_out, _bu, _bv, _face, _x[_k], _y[_k], _z[_k]);
        __trenchbroom_bake_corner(_out, _au, _av, _face, _x[_i], _y[_i], _z[_i]);
        // and around the corner to the next edge
        var _cu = clamp(_u[_k] + _eu[_k], _u1, _u2), _cv = clamp(_v[_k] + _ev[_k], _v1, _v2);
        var _tu = clamp(_u[_k] + clamp(_eu[_i] + _eu[_k], -1.5, 1.5), _u1, _u2), _tv = clamp(_v[_k] + clamp(_ev[_i] + _ev[_k], -1.5, 1.5), _v1, _v2);
        __trenchbroom_bake_corner(_out, _u[_k], _v[_k], _face, _x[_k], _y[_k], _z[_k]);
        __trenchbroom_bake_corner(_out, _bu, _bv, _face, _x[_k], _y[_k], _z[_k]);
        __trenchbroom_bake_corner(_out, _tu, _tv, _face, _x[_k], _y[_k], _z[_k]);
        __trenchbroom_bake_corner(_out, _u[_k], _v[_k], _face, _x[_k], _y[_k], _z[_k]);
        __trenchbroom_bake_corner(_out, _tu, _tv, _face, _x[_k], _y[_k], _z[_k]);
        __trenchbroom_bake_corner(_out, _cu, _cv, _face, _x[_k], _y[_k], _z[_k]);
    }
}

/// @ignore
function __trenchbroom_bake_corner(_out, _u, _v, _n, _x, _y, _z)
{
    buffer_write(_out, buffer_f32, _u);
    buffer_write(_out, buffer_f32, _v);
    buffer_write(_out, buffer_f32, 0);
    buffer_write(_out, buffer_f32, _n.nx);
    buffer_write(_out, buffer_f32, _n.ny);
    buffer_write(_out, buffer_f32, _n.nz);
    buffer_write(_out, buffer_f32, _x);
    buffer_write(_out, buffer_f32, _y);
    buffer_write(_out, buffer_f32, _z);
    repeat (3) buffer_write(_out, buffer_f32, -10000000);
    repeat (3) buffer_write(_out, buffer_f32, 10000000);
}

/// @ignore Triangles that throw shadows: places only
function __trenchbroom_cast_face(_out, _p)
{
    var _count = array_length(_p);
    for (var _j = 3; _j < _count - 3; _j += 3) for (var _z = 0; _z < 3; _z++)
    {
        var _g = _z == 0 ? 0 : (_z == 1 ? _j : _j + 3);
        buffer_write(_out, buffer_f32, _p[_g]);
        buffer_write(_out, buffer_f32, _p[_g + 1]);
        buffer_write(_out, buffer_f32, _p[_g + 2]);
    }
}

/// @ignore A patch: its triangles, its light places and its shadow
function __trenchbroom_patch_write(_out, _patch, _size, _bake, _casters)
{
    static _order = [0, 0, 1, 1, 1, 0, 0, 0, 0, 1, 1, 1];
    var _cols = _patch.columns, _rows = _patch.rows, _grid = _patch.grid, _r = _patch.place;
    for (var _c = 0; _c < _cols - 1; _c++) for (var _k = 0; _k < _rows - 1; _k++) for (var _i = 0; _i < 12; _i += 2)
    {
        var _gc = _c + _order[_i], _gr = _k + _order[_i + 1], _g = _grid[_gc * _rows + _gr];
        buffer_write(_out, buffer_f32, _g[0]);
        buffer_write(_out, buffer_f32, _g[1]);
        buffer_write(_out, buffer_f32, _g[2]);
        buffer_write(_out, buffer_f32, _g[5]);
        buffer_write(_out, buffer_f32, _g[6]);
        buffer_write(_out, buffer_f32, _g[7]);
        buffer_write(_out, buffer_u32, 0xFFFFFFFF);
        buffer_write(_out, buffer_f32, _g[3]);
        buffer_write(_out, buffer_f32, _g[4]);
        buffer_write(_out, buffer_f32, _r == undefined ? 0 : (_r[0] + 1.5 + _gc / (_cols - 1) * (_r[2] - 3)) / _size);
        buffer_write(_out, buffer_f32, _r == undefined ? 0 : (_r[1] + 1.5 + _gr / (_rows - 1) * (_r[3] - 3)) / _size);
        if (_casters != -1)
        {
            buffer_write(_casters, buffer_f32, _g[0]);
            buffer_write(_casters, buffer_f32, _g[1]);
            buffer_write(_casters, buffer_f32, _g[2]);
        }
    }
    if (_bake == -1 || _r == undefined) return;
    // one column and row more on each side, at the edge's place, for the border
    for (var _c = -1; _c < _cols; _c++) for (var _k = -1; _k < _rows; _k++) for (var _i = 0; _i < 12; _i += 2)
    {
        var _gc = _c + _order[_i], _gr = _k + _order[_i + 1], _g = _grid[clamp(_gc, 0, _cols - 1) * _rows + clamp(_gr, 0, _rows - 1)];
        var _u = _r[0] + 1.5 + _gc / (_cols - 1) * (_r[2] - 3), _v = _r[1] + 1.5 + _gr / (_rows - 1) * (_r[3] - 3);
        if (_gc < 0) _u = _r[0]; else if (_gc >= _cols) _u = _r[0] + _r[2];
        if (_gr < 0) _v = _r[1]; else if (_gr >= _rows) _v = _r[1] + _r[3];
        __trenchbroom_bake_corner(_bake, _u, _v, { nx: _g[5], ny: _g[6], nz: _g[7] }, _g[0], _g[1], _g[2]);
    }
}

// The self-test: what must come out is in datafiles/test/expected.json, worked out by tools/make_test_maps.py in another way.

function t_ok(_ok, _text)
{
    with (obj_demo_test)
    {
        if (_ok) passed++;
        else { failed++; t_log("FAIL " + stage_name + ": " + _text); }
    }
    return _ok;
}

function t_near(_a, _b, _e, _text)
{
    return t_ok(is_numeric(_a) && abs(_a - _b) <= _e, $"{_text}: {_a} instead of {_b}");
}

function t_log(_text)
{
    show_debug_message("[GMTrenchBroom autotest] " + _text);
    with (obj_demo_test) lines += _text + "\n";
}

/// Adds numbers to the sum that must be the same on all platforms
function t_sum(_v)
{
    with (obj_demo_test) total = (total * 31 + round(_v * 1000)) mod 1000000007;
}

/// Saves what is in a surface. A browser sends it to the test server
function t_picture(_surface, _name)
{
    var _file = "gmtrenchbroom_autotest_" + _name;
    if (os_browser == browser_not_a_browser) { surface_save(_surface, _file + ".png"); exit; }
    var _w = surface_get_width(_surface), _h = surface_get_height(_surface), _b = buffer_create(_w * _h * 4, buffer_fixed, 1);
    buffer_get_surface(_b, _surface, 0);
    t_post($"{_file}.{_w}x{_h}.rgba", buffer_base64_encode(_b, 0, _w * _h * 4));
    buffer_delete(_b);
}

function t_post(_name, _body)
{
    var _m = ds_map_create();
    _m[? "Content-Type"] = "text/plain";
    http_request("save?name=" + _name, "POST", _m, _body);
    ds_map_destroy(_m);
}

/// A level for pictures. In a browser the textures come a while after loading, so it is one that was loaded before and waited for
function t_ready(_file, _options)
{
    with (obj_demo_test)
    {
        for (var _i = 0; _i < array_length(waiting); _i++) if (waiting_files[_i] == _file) return waiting[_i];
    }
    return trenchbroom_load(_file, _options);
}

/// Draws a level into a surface from a place
function t_view(_level, _x, _y, _z, _direction, _pitch, _w = 320, _h = 240, _fov = 70, _bright = 1)
{
    var _s = surface_create(_w, _h);
    surface_set_target(_s);
    draw_clear(#203040);
    trenchbroom_camera(_x, _y, _z, _direction, _pitch, _fov);
    trenchbroom_draw(_level, _bright);
    surface_reset_target();
    return _s;
}

/// The colour of a point of a surface in words: which corner of the test picture is it?
function t_color(_surface, _x, _y)
{
    var _c = surface_getpixel(_surface, _x, _y), _r = color_get_red(_c), _g = color_get_green(_c), _b = color_get_blue(_c), _m = max(_r, _g, _b);
    if (_m < 30) return "black";
    if (min(_r, _g, _b) > _m * 0.8) return "white";
    return _r == _m ? "red" : (_g == _m ? "green" : "blue");
}

function t_light(_surface, _x, _y) { var _c = surface_getpixel(_surface, _x, _y); return (color_get_red(_c) + color_get_green(_c) + color_get_blue(_c)) / 3; }

function t_json(_file)
{
    var _b = buffer_load(_file), _s = buffer_read(_b, buffer_text);
    buffer_delete(_b);
    return json_parse(_s);
}

/// Volume and surface of a brush from its sides
function t_measure(_brush)
{
    var _v = 0, _all = 0, _corners = 0;
    for (var _i = 0; _i < array_length(_brush.faces); _i++)
    {
        var _p = _brush.faces[_i].points, _n = array_length(_p), _x = 0, _y = 0, _z = 0, _f = _brush.faces[_i];
        for (var _k = 3; _k < _n - 3; _k += 3)
        {
            var _ax = _p[_k] - _p[0], _ay = _p[_k + 1] - _p[1], _az = _p[_k + 2] - _p[2], _bx = _p[_k + 3] - _p[0], _by = _p[_k + 4] - _p[1], _bz = _p[_k + 5] - _p[2];
            _x += _ay * _bz - _az * _by;
            _y += _az * _bx - _ax * _bz;
            _z += _ax * _by - _ay * _bx;
        }
        // the corners go around the normal, so this is more than 0
        var _a = (_x * _f.nx + _y * _f.ny + _z * _f.nz) / 2;
        _all += _a;
        _v += _a * _brush.planes[_i * 4 + 3] / 3;
        _corners += _n div 3;
    }
    return [_v, _all, _corners];
}

function t_shapes()
{
    var _e = t_json("test/expected.json").shapes;
    for (var _m = 0; _m < 2; _m++)
    {
        var _name = _m == 0 ? "standard" : "valve", _level = trenchbroom_load($"test/shapes_{_name}.map");
        if (!t_ok(_level != undefined, $"{_name}: {trenchbroom_last_error()}")) continue;
        t_ok(_level.map_format == (_m == 0 ? "Standard" : "Valve"), $"{_name}: format {_level.map_format}");
        t_ok(array_length(_level.warnings) == 0, $"{_name}: warnings {_level.warnings}");
        if (!t_ok(array_length(_level.brushes) == array_length(_e), $"{_name}: {array_length(_level.brushes)} brushes")) continue;
        for (var _i = 0; _i < array_length(_e); _i++)
        {
            var _b = _level.brushes[_i], _w = _e[_i], _g = t_measure(_b), _what = $"{_name}, {_w.what}", _bad = 0, _worst = 0;
            t_near(_g[0], _w.volume, max(0.01, _w.volume * 0.00002), _what + " volume");
            t_near(_g[1], _w.area, max(0.01, _w.area * 0.00002), _what + " surface");
            t_ok(array_length(_b.faces) == _w.sides && _g[2] == _w.corners, $"{_what}: {array_length(_b.faces)} sides, {_g[2]} corners");
            t_sum(_g[0]);
            t_sum(_g[1]);
            // the picture's place at each corner, in the triangles that are drawn
            var _mesh = _level.entities[0].meshes[0], _found = 0;
            for (var _k = 0; _k < array_length(_w.uvs); _k++)
            {
                var _q = _w.uvs[_k], _f = _b.faces[_q[0]], _best = 1000;
                for (var _j = 0; _j < array_length(_f.points); _j += 3)
                {
                    var _far = point_distance_3d(_q[1], _q[2], _q[3], _f.points[_j], _f.points[_j + 1], _f.points[_j + 2]);
                    if (_far > 0.02) continue;
                    var _u = (_f.points[_j] * _f.u[0] + _f.points[_j + 1] * _f.u[1] + _f.points[_j + 2] * _f.u[2] + _f.u[3]) / 64, _v = (_f.points[_j] * _f.u[4] + _f.points[_j + 1] * _f.u[5] + _f.points[_j + 2] * _f.u[6] + _f.u[7]) / 64;
                    _best = min(_best, max(abs(_u - _q[4]), abs(_v - _q[5])));
                }
                _worst = max(_worst, _best);
            }
            t_near(_worst, 0, 0.001, _what + " places of the picture");
        }
        // the same in the triangles: each corner of the first shapes, whole pictures apart
        var _b = _level.entities[0].meshes[0], _off = 0, _bad = 0, _n = 0;
        for (var _i = 0; _i < 8; _i++)
        {
            var _faces = _level.brushes[_i].faces;
            for (var _k = 0; _k < array_length(_faces); _k++)
            {
                var _f = _faces[_k], _count = (array_length(_f.points) div 3 - 2) * 3;
                for (var _j = 0; _j < _count; _j++)
                {
                    var _x = buffer_peek(_b.buffer, _off, buffer_f32), _y = buffer_peek(_b.buffer, _off + 4, buffer_f32), _z = buffer_peek(_b.buffer, _off + 8, buffer_f32);
                    var _u = buffer_peek(_b.buffer, _off + 28, buffer_f32) - (_x * _f.u[0] + _y * _f.u[1] + _z * _f.u[2] + _f.u[3]) / 64, _v = buffer_peek(_b.buffer, _off + 32, buffer_f32) - (_x * _f.u[4] + _y * _f.u[5] + _z * _f.u[6] + _f.u[7]) / 64;
                    if (abs(_u - round(_u)) > 0.001 || abs(_v - round(_v)) > 0.001 || abs(buffer_peek(_b.buffer, _off + 12, buffer_f32) - _f.nx) > 0.0001) _bad++;
                    _off += 44;
                    _n++;
                }
            }
        }
        t_ok(_bad == 0 && _n > 300, $"{_name}: {_bad} of {_n} corners of triangles are wrong");
        trenchbroom_free(_level);
        trenchbroom_free(_level);       // twice does no harm
    }
    // sides at exactly 45 degrees: the same axis as in the real editor
    var _ties = t_json("test/expected.json").ties, _t = trenchbroom_load("test/ties.map", { light: false, hide_faces: false }), _side = 0, _other = 0;
    for (var _i = 0; _i < array_length(_t.brushes); _i++) for (var _k = 0; _k < array_length(_t.brushes[_i].faces); _k++)
    {
        var _u = _t.brushes[_i].faces[_k].u, _axis = _u[0] == 0 ? "x" : (_u[5] == 0 ? "y" : "z");
        if (string_char_at(_ties, ++_side) != _axis) _other++;
    }
    t_ok(_side == string_length(_ties) && _side > 300 && _other == 0, $"{_other} of {_side} sides at 45 degrees are not as in the editor");
    trenchbroom_free(_t);
    // scale, and no light
    var _l = trenchbroom_load("test/shapes_valve.map", { scale: 1 / 32, light: false });
    t_ok(_l != undefined && _l.light_size == 0, "scale");
    t_near(t_measure(_l.brushes[0])[0] * 32768, 786432, 1, "volume at a scale of 1/32");
    var _f = _l.brushes[2].faces[1], _p = _f.points;
    t_near((_p[0] * _f.u[0] + _p[1] * _f.u[1] + _p[2] * _f.u[2] + _f.u[3] - _p[3] * _f.u[0] - _p[4] * _f.u[1] - _p[5] * _f.u[2] - _f.u[3]) mod 64, 0, 0.01, "picture at a scale of 1/32");
    trenchbroom_free(_l);
}

function t_hidden()
{
    var _e = t_json("test/expected.json").hidden, _level = trenchbroom_load("test/hidden.map"), _sum = 0;
    t_ok(_level != undefined, trenchbroom_last_error());
    for (var _i = 0; _i < array_length(_e); _i++)
    {
        var _n = 0;
        for (var _k = 0; _k < array_length(_level.brushes[_i].faces); _k++) if (_level.brushes[_i].faces[_k].hidden) _n++;
        t_ok(_n == _e[_i], $"brush {_i}: {_n} sides hidden instead of {_e[_i]}");
        _sum += _n;
    }
    t_ok(_level.stats.hidden == _sum, "the number of hidden sides");
    var _triangles = _level.stats.triangles;
    trenchbroom_free(_level);
    _level = trenchbroom_load("test/hidden.map", { hide_faces: false });
    t_ok(_level.stats.hidden == 0 && _level.stats.triangles == _triangles + _sum * 2, "nothing hidden when it is off");
    trenchbroom_free(_level);
}

function t_things()
{
    var _level = trenchbroom_load("test/things.map"), _w = _level.entities[0];
    t_ok(trenchbroom_get(_w, "message") == "The \"first\" level", $"a text with quotes: {trenchbroom_get(_w, "message")}");
    t_ok(array_length(_w.brushes) == 5, $"the world has {array_length(_w.brushes)} brushes: one layer stays out");
    t_ok(array_length(trenchbroom_entities(_level)) == 7, $"{array_length(trenchbroom_entities(_level))} entities");
    t_ok(array_length(_level.groups) == 5, $"{array_length(_level.groups)} layers and groups");
    t_ok(_level.brushes[3].layer_name == "Furniture" && _level.brushes[4].group_name == "Table" && _level.brushes[4].layer_name == "Furniture", "names of layers and groups");
    t_ok(array_length(trenchbroom_entities(_level, "light*")) == 1 && array_length(trenchbroom_entities(_level, "light")) == 0, "a lamp in an omitted layer stays out");
    var _a = trenchbroom_find(_level, "one")[0], _b = trenchbroom_find(_level, "two")[0];
    t_ok(_a.x == 10 && _a.y == -20 && _a.z == 30 && _a.angle == 90 && _a.group_name == "Inner" && _a.layer_name == "Furniture", $"a thing: {_a.x} {_a.y} {_a.z} {_a.angle} {_a.group_name} {_a.layer_name}");
    t_ok(_b.angle == 45 && _b.pitch == 30 && _b.roll == 10, $"three angles: {_b.angle} {_b.pitch} {_b.roll}");
    t_ok(trenchbroom_get(_a, "nothing") == undefined && trenchbroom_get(_a, "nothing", 3) == 3 && trenchbroom_get_real(_a, "speed_up") == 2.5 && trenchbroom_get_real(_a, "title", 9) == 9 && trenchbroom_get_real(_b, "big") == 1000, "numbers");
    t_ok(trenchbroom_get_numbers(_a, "color_of")[1] == 128 && trenchbroom_get_numbers(_a, "title") == undefined && trenchbroom_get_color(_a, "color_of") == make_color_rgb(255, 128, 0), "several numbers and a colour");
    var _d = trenchbroom_find(_level, "gate")[0], _t = trenchbroom_entities(_level, "trigger*")[0];
    t_ok(_d.pitch == 90 && _d.x == 32 && _d.y == -208 && _d.z == 48 && _d.solid && !_t.solid, "a door and a trigger");
    t_ok(array_length(_level.warnings) == 0, $"warnings: {_level.warnings}");
    // instances
    var _made = trenchbroom_spawn(_level, 50);
    t_ok(array_length(_made) == 4 && instance_number(obj_tb_thing) == 2 && instance_number(obj_tb_mover) == 2, $"{array_length(_made)} instances");
    var _i = _a.instance, _j = _b.instance;
    t_ok(_i.x == 10 && _i.y == -20 && _i.z == 30 && _i.direction == 90 && _i.image_angle == 90 && _i.depth == 50, "where it is");
    t_ok(_i.speed_up == 2.5 && _i.title == "Hello world" && _i.count == 7 && string_pos("Hello world 2.5", _i.saw) == 1, $"its variables, in its Create event too: {_i.saw}");
    t_ok(_i.target == _j && _j.target == noone && _i.ready_with == _j && _i.targetname == "one", "what it points at");
    t_ok(_i.tb_entity == _a && _i.tb_level == _level && trenchbroom_targets(_a)[0] == _j, "its entity");
    trenchbroom_despawn(_level);
    t_ok(instance_number(obj_tb_thing) == 0 && instance_number(obj_tb_mover) == 0 && _a.instance == noone, "despawn");
    _made = trenchbroom_spawn(_level, 0, { obj_tb_mover: -1, no_such_object: obj_tb_thing });
    t_ok(array_length(_made) == 3 && instance_number(obj_tb_mover) == 0, "other objects for classes");
    trenchbroom_despawn(_level);
    trenchbroom_free(_level);
    // what the .fgd file says about the variables
    _level = trenchbroom_load("test/things.map", { fgd: "test/things.fgd", omitted: true });
    t_ok(array_length(trenchbroom_entities(_level, "light")) == 1 && array_length(_level.entities[0].brushes) == 6, "omitted layers when asked for");
    trenchbroom_spawn(_level);
    _i = trenchbroom_find(_level, "one")[0].instance;
    t_ok(is_string(_i.count) && _i.count == "7" && _i.color_of == make_color_rgb(255, 128, 0) && _i.title == "Hello world", "kinds of values from the .fgd file");
    trenchbroom_despawn(_level);
    trenchbroom_free(_level);
}

function t_patches()
{
    var _level = trenchbroom_load("test/patches.map");
    t_ok(array_length(_level.patches) == 2 && array_length(_level.warnings) == 0, $"{array_length(_level.patches)} patches, {_level.warnings}");
    var _p = _level.patches[0], _q = _level.patches[1], _worst = 0;
    t_ok(_p.columns == 2 && _p.rows == 2, "a flat one needs no steps");
    for (var _i = 0; _i < array_length(_q.grid); _i++) { var _g = _q.grid[_i]; _worst = max(_worst, abs(point_distance(200, 0, _g[0], _g[2]) - 64)); }
    t_ok(_q.columns > 4 && _worst < 4.0, $"a quarter of a tube: {_q.columns} columns, {_worst} from round");
    var _hit = trenchbroom_ray(_level, 20, -20, 100, 20, -20, -100);
    t_ok(_hit != undefined && abs(_hit.z - 32) < 2.1 && _hit.brush.patch, "a ray from above onto a patch");
    _hit = trenchbroom_ray(_level, 170, -60, 200, 170, -60, 4);
    t_ok(_hit != undefined && abs(_hit.z - 59.3) < 2, $"a ray onto the tube {_hit}");
    // the front is where the editor has it: up and outwards. And all triangles go round the same way, those of brushes too
    t_ok(_p.grid[0][7] == 1 && _q.grid[0][5] < -0.9, $"the front: {_p.grid[0]}, {_q.grid[0]}");
    var _ways = [0, 0], _meshes = _level.entities[0].meshes;
    for (var _i = 0; _i < array_length(_meshes); _i++) for (var _k = 0; _k < _meshes[_i].count; _k += 3)
    {
        var _b = _meshes[_i].buffer, _c = [];
        for (var _j = 0; _j < 12; _j++) array_push(_c, buffer_peek(_b, (_k + (_j div 4 < 3 ? _j div 4 : 0)) * 44 + (_j mod 4 < 3 ? _j mod 4 : 5) * 4, buffer_f32));
        var _ax = _c[4] - _c[0], _ay = _c[5] - _c[1], _az = _c[6] - _c[2], _bx = _c[8] - _c[0], _by = _c[9] - _c[1], _bz = _c[10] - _c[2];
        var _b0 = buffer_peek(_b, _k * 44 + 12, buffer_f32), _b1 = buffer_peek(_b, _k * 44 + 16, buffer_f32), _b2 = buffer_peek(_b, _k * 44 + 20, buffer_f32);
        _ways[(_ay * _bz - _az * _by) * _b0 + (_az * _bx - _ax * _bz) * _b1 + (_ax * _by - _ay * _bx) * _b2 > 0 ? 1 : 0]++;
    }
    t_ok(min(_ways[0], _ways[1]) == 0 && max(_ways[0], _ways[1]) > 20, $"which way round the triangles go: {_ways}");
    trenchbroom_free(_level);
}

/// The maps that the real editor opened and saved again hold the same levels as those it was given
function t_editor()
{
    var _names = ["shapes_standard", "shapes_valve", "things", "patches"];
    for (var _m = 0; _m < array_length(_names); _m++)
    {
        var _given = _names[_m] == "shapes_valve" ? "editor_shapes_valve_given" : _names[_m];   // that one was made by an older make_test_maps.py
        var _a = trenchbroom_load($"test/{_given}.map", { light: false }), _b = trenchbroom_load($"test/editor_{_names[_m]}.map", { light: false });
        if (!t_ok(_a != undefined && _b != undefined, $"{_names[_m]}: {trenchbroom_last_error()}")) continue;
        t_ok(array_length(_b.warnings) == array_length(_a.warnings) && _a.map_format == _b.map_format, $"{_names[_m]}: {_b.warnings}, {_b.map_format}");
        if (!t_ok(array_length(_a.brushes) == array_length(_b.brushes) && array_length(_a.entities) == array_length(_b.entities) && array_length(_a.patches) == array_length(_b.patches), $"{_names[_m]}: not as many things")) continue;
        // the editor changes the order of sides, shapes and things: each is looked for by what it is
        var _worst = 0, _sides = 0, _other = 0;
        for (var _i = 0; _i < array_length(_a.brushes); _i++)
        {
            var _x = _a.brushes[_i], _y = undefined;
            for (var _k = 0; _k < array_length(_b.brushes) && _y == undefined; _k++)
            {
                var _t = _b.brushes[_k];
                if (max(abs(_x.x1 - _t.x1), abs(_x.y1 - _t.y1), abs(_x.z1 - _t.z1), abs(_x.x2 - _t.x2), abs(_x.y2 - _t.y2), abs(_x.z2 - _t.z2)) < 0.02) _y = _t;
            }
            if (_y == undefined || array_length(_x.faces) != array_length(_y.faces) || _x.layer_name != _y.layer_name || _x.group_name != _y.group_name || _a.entities[_x.entity].classname != _b.entities[_y.entity].classname) { _other++; continue; }
            if (_x.patch) continue;                             // the bodies of patches have no pictures
            for (var _k = 0; _k < array_length(_x.faces); _k++)
            {
                var _f = _x.faces[_k], _g = undefined;
                for (var _j = 0; _j < array_length(_y.faces) && _g == undefined; _j++)
                    if (_f.nx * _y.faces[_j].nx + _f.ny * _y.faces[_j].ny + _f.nz * _y.faces[_j].nz > 0.999) _g = _y.faces[_j];
                if (_g == undefined || array_length(_f.points) != array_length(_g.points) || _f.texture != _g.texture && _a.textures[_f.texture].name != _b.textures[_g.texture].name) { _other++; continue; }
                _sides++;
                for (var _j = 0; _j < array_length(_f.points); _j += 3)
                {
                    var _px = _f.points[_j], _py = _f.points[_j + 1], _pz = _f.points[_j + 2], _near = 1000;
                    for (var _c = 0; _c < array_length(_g.points); _c += 3) _near = min(_near, point_distance_3d(_px, _py, _pz, _g.points[_c], _g.points[_c + 1], _g.points[_c + 2]));
                    _worst = max(_worst, _near);
                    // the place of the picture there
                    for (var _c = 0; _c < 8; _c += 4)
                        _worst = max(_worst, abs(_px * (_f.u[_c] - _g.u[_c]) + _py * (_f.u[_c + 1] - _g.u[_c + 1]) + _pz * (_f.u[_c + 2] - _g.u[_c + 2]) + _f.u[_c + 3] - _g.u[_c + 3]));
                }
            }
        }
        t_ok(_other == 0 && _sides > 5 && _worst < 0.02, $"{_names[_m]}: {_other} shapes or sides differ, {_worst} units at most");
        _other = 0;
        for (var _i = 0; _i < array_length(_a.entities); _i++)
        {
            var _e = _a.entities[_i], _o = undefined;
            for (var _k = 0; _k < array_length(_b.entities) && _o == undefined; _k++)
                if (_b.entities[_k].classname == _e.classname && trenchbroom_get(_b.entities[_k], "origin", "") == trenchbroom_get(_e, "origin", "")) _o = _b.entities[_k];
            if (_o == undefined) { _other++; t_log($"{_e.classname} is gone"); continue; }
            for (var _k = 0; _k < array_length(_e.names); _k++)
                if (string_char_at(_e.names[_k], 1) != "_" && trenchbroom_get(_o, _e.names[_k], "?") != _e.values[_k]) { _other++; t_log($"{_e.classname} {_e.names[_k]}: {_e.values[_k]} became {trenchbroom_get(_o, _e.names[_k], "?")}"); }
        }
        t_ok(_other == 0, $"{_names[_m]}: {_other} properties differ");
        _worst = 0;
        for (var _i = 0; _i < array_length(_a.patches); _i++) for (var _k = 0; _k < array_length(_a.patches[_i].grid); _k++) for (var _j = 0; _j < 8; _j++)
            _worst = max(_worst, abs(_a.patches[_i].grid[_k][_j] - _b.patches[_i].grid[_k][_j]));
        t_ok(_worst < 0.001, $"{_names[_m]}: patches differ by {_worst}");
        trenchbroom_free(_a);
        trenchbroom_free(_b);
    }
    // one that was made with the mouse: the floor and the lamp of the first level, a wall, a start
    var _l = trenchbroom_load("test/editor_first.map", { light: false });
    if (!t_ok(_l != undefined && array_length(_l.brushes) == 2 && array_length(_l.entities) == 3 && array_length(_l.warnings) == 0, "a level made by hand")) exit;
    trenchbroom_spawn(_l);
    var _start = _l.entities[2].instance;
    t_ok(instance_exists(_start) && _start.object_index == obj_tb_start && _start.x == 16 && _start.y == 96 && _start.z == 0 && _start.direction == 0, "its start");
    var _hit = trenchbroom_ray(_l, 0, 96, 8, 0, 0, 8);
    t_ok(_hit != undefined && _hit.y == 48 && _hit.texture == "demo/brick", $"its wall {_hit}");
    trenchbroom_despawn(_l);
    trenchbroom_free(_l);
}

function t_solid()
{
    var _level = trenchbroom_load("test/walk.map", { light: false }), _h = trenchbroom_ray(_level, 0, 0, 60, 400, 0, 60);
    t_ok(_h != undefined && _h.x == 200 && _h.nx == -1 && _h.part == 0.5 && _h.texture == "demo/brick" && _h.entity.index == 0, $"a ray to the wall");
    t_ok(trenchbroom_ray(_level, 0, 0, 60, 199, 0, 60) == undefined && trenchbroom_ray(_level, 0, 0, 60, 0, 0, 600) == undefined, "nothing there");
    _h = trenchbroom_ray(_level, 0, -380, 100, 0, 380, -20);
    t_ok(_h != undefined && abs(_h.z) < 0.001 && _h.nz == 1, "the floor, slanted");
    _h = trenchbroom_ray(_level, 208, 0, 60, 400, 0, 60);
    t_ok(_h != undefined && _h.inside && _h.part == 0, "from the inside of a wall");
    // many rays: the quick way finds the same as trying every brush
    var _bad = 0, _hits = 0, _out = [0];
    random_set_seed(5);
    for (var _i = 0; _i < 300; _i++)
    {
        var _a = irandom_range(-480, 480), _b = irandom_range(-480, 480), _c = irandom_range(2, 200), _d = irandom_range(-480, 480), _e = irandom_range(-480, 480), _f = irandom_range(-10, 200), _best = 2;
        _h = trenchbroom_ray(_level, _a, _b, _c, _d, _e, _f);
        for (var _k = 0; _k < array_length(_level.brushes); _k++) _best = min(_best, __trenchbroom_line(_level.brushes[_k], _a, _b, _c, _d, _e, _f, _out));
        if (_h == undefined ? _best <= 1 : abs(_best - _h.part) > 0.0000001) _bad++;
        if (_h != undefined) _hits++;
    }
    t_ok(_bad == 0 && _hits > 100, $"{_bad} of 300 rays differ, {_hits} hit something");
    var _in = trenchbroom_inside(_level, 208, 0, 60);
    t_ok(_in != undefined && _in.texture == "demo/brick" && _in.solid && trenchbroom_inside(_level, 150, 0, 60) == undefined, "inside a wall");
    // a moved and a turned entity
    var _lift = trenchbroom_find(_level, "lift")[0];
    trenchbroom_entity_move(_lift, 0, 0, 100);
    _h = trenchbroom_ray(_level, 0, 365, 300, 0, 365, 1);
    t_ok(_h != undefined && abs(_h.z - 116) < 0.001 && _h.entity == _lift, $"a lift that is up: {_h}");
    trenchbroom_entity_move(_lift, 0, 0, 0, 90);
    t_ok(trenchbroom_ray(_level, 50, 365, 100, 50, 365, 8) == undefined, "turned away");
    _h = trenchbroom_ray(_level, 0, 296, 10, 0, 250, 10);
    t_ok(_h == undefined, "before it");
    _h = trenchbroom_ray(_level, 0, 250, 10, 0, 365, 10);
    t_ok(_h != undefined && abs(_h.y - 301) < 0.001 && abs(_h.ny + 1) < 0.0001 && _h.entity == _lift, $"its end is there now: {_h}");
    trenchbroom_entity_move(_lift, 0, 0, 0);
    // pushed out of things
    var _p = trenchbroom_push(_level, 190, 0, 5, 16, 56);
    t_ok(_p.hit && abs(_p.x - 184) < 0.02 && _p.y == 0 && !_p.stuck && abs(_p.nx + 1) < 0.0001, $"out of a wall: {_p.x}");
    _p = trenchbroom_push(_level, 208, 520, 64, 16);
    t_ok(_p.hit && abs(point_distance(208, 512, _p.x, _p.y) - 16) < 0.05, "a ball at the end of a wall");
    _p = trenchbroom_push(_level, -5, -195, 20, 10);
    t_ok(_p.hit && abs(point_distance_3d(0, -200, 24, _p.x, _p.y, _p.z + 10) - 10) < 0.02, $"a ball on a corner of a block: {point_distance_3d(0, -200, 24, _p.x, _p.y, _p.z + 10)}");
    _p = trenchbroom_push(_level, 0, 0, 1, 16, 56);
    t_ok(!_p.hit && _p.z == 1, "nothing in the way");
    trenchbroom_free(_level);
    _level = trenchbroom_load("test/things.map", { light: false });
    t_ok(array_length(trenchbroom_touching(_level, -60, 60, 0, 16, 56)) == 1 && array_length(trenchbroom_touching(_level, -10, 60, 0, 16, 56)) == 0, "in a trigger and beside it");
    trenchbroom_free(_level);
}

/// Walks so many seconds and adds where it came to
function t_go(_w, _vx, _vy, _seconds, _steps = 60)
{
    repeat (round(_seconds * _steps)) _w.move(_vx, _vy, 1 / _steps);
    return _w;
}

function t_walk()
{
    var _level = trenchbroom_load("test/walk.map", { light: false });
    for (var _k = 0; _k < 3; _k++)
    {
        var _fps = [60, 30, 144][_k], _at = $"at {_fps} steps a second", _w = new TrenchBroomWalker(_level, 0, 0, 100);
        t_go(_w, 0, 0, 2, _fps);
        t_ok(_w.on_ground && abs(_w.z) < 0.02 && _w.vz == 0, $"falls to the floor {_at}: {_w.z}");
        t_go(_w, 200, 0, 2, _fps);
        t_near(_w.x, 184, 0.05, "stops at the wall " + _at);
        t_go(_w, 200, 100, 1, _fps);
        t_ok(abs(_w.x - 184) < 0.05 && abs(_w.y - 100) < 2, $"slides along it {_at}: {_w.x} {_w.y}");
        _w = new TrenchBroomWalker(_level, -150, 0, 0);
        t_go(_w, -150, 0, 1.4, _fps);
        t_ok(_w.x < -330 && _w.on_ground && _w.z > 111.9, $"up the stairs {_at}: {_w.x} {_w.z}");
        t_go(_w, 150, 0, 1.4, _fps);
        t_ok(_w.x > -160 && _w.on_ground && abs(_w.z) < 0.05, $"and down again {_at}: {_w.x} {_w.z}");
        _w = new TrenchBroomWalker(_level, 30, -100, 0);
        t_go(_w, 0, -150, 1, _fps);
        t_ok(abs(_w.y + 184) < 0.05 && _w.z < 0.05, $"a block that is too high for a step {_at}: {_w.y} {_w.z}");
        _w = new TrenchBroomWalker(_level, -100, -350, 0);
        t_go(_w, 120, 0, 1.2, _fps);
        t_near(_w.z, (_w.x + 66) * 96 / 166 - 16 + 16 / dcos(30.04), 1, "up a slope of 30 degrees " + _at);
        var _z = _w.z, _x = _w.x;
        t_go(_w, 0, 0, 1, _fps);
        t_ok(abs(_w.z - _z) < 0.02 && abs(_w.x - _x) < 0.02 && _w.on_ground, $"stands on the slope {_at}");
        _w = new TrenchBroomWalker(_level, -262, -350, 0);
        t_go(_w, 120, 0, 1.2, _fps);
        t_ok(_w.z < 20, $"not up a slope of 60 degrees {_at}: {_w.z}");
        _w = new TrenchBroomWalker(_level, 64, 100, 0);
        t_go(_w, 0, 150, 0.9, _fps);
        t_ok(_w.y > 230 && _w.z < 0.05, $"under a table {_at}: {_w.y}");
        _w.vz = 400;
        t_go(_w, 0, 0, 0.5, _fps);
        t_ok(_w.z < 8.1, $"its head stops at the table {_at}: {_w.z}");
        // the jump
        _w = new TrenchBroomWalker(_level, 0, 0, 0);
        t_go(_w, 0, 0, 0.1, _fps);
        _w.vz = 300;
        var _top = 0;
        repeat (_fps) { _w.move(0, 0, 1 / _fps); _top = max(_top, _w.z); }
        t_near(_top, 300 * 300 / 1600, 0.4, "how high it jumps " + _at);
        t_sum(round(_w.z * 10));
        // a lift that goes up and turns
        var _lift = trenchbroom_find(_level, "lift")[0];
        trenchbroom_entity_move(_lift, 0, 0, 0);
        _w = new TrenchBroomWalker(_level, 40, 365, 16);
        t_go(_w, 0, 0, 0.2, _fps);
        for (var _i = 1; _i <= _fps; _i++) { trenchbroom_entity_move(_lift, 0, 0, _i / _fps * 100); _w.move(0, 0, 1 / _fps); }
        t_ok(_w.on_ground && abs(_w.z - 116) < 0.05 && _w.ground == _lift, $"a lift carries it {_at}: {_w.z}");
        for (var _i = 1; _i <= _fps; _i++) { trenchbroom_entity_move(_lift, 0, 0, 100 - _i / _fps * 100); _w.move(0, 0, 1 / _fps); }
        t_ok(_w.on_ground && abs(_w.z - 16) < 0.05, $"and down {_at}: {_w.z}");
        var _turned = 0;
        for (var _i = 1; _i <= _fps; _i++) { trenchbroom_entity_move(_lift, 0, 0, 0, _i / _fps * 90); _w.move(0, 0, 1 / _fps); _turned += _w.turned; }
        t_ok(abs(_w.x) < 0.2 && abs(_w.y - 325) < 0.2 && abs(_turned - 90) < 0.01, $"one that turns carries it around {_at}: {_w.x} {_w.y} {_turned}");
        trenchbroom_entity_move(_lift, 0, 0, 0);
    }
    // a long way down in few steps: nothing falls through the floor
    var _w = new TrenchBroomWalker(_level, 0, 0, 6000);
    repeat (40) _w.move(0, 0, 0.25);
    t_ok(_w.on_ground && abs(_w.z) < 0.05, $"from very high, with steps of a quarter of a second: {_w.z}");
    _w = new TrenchBroomWalker(_level, 0, 0, 0);
    repeat (10) _w.move(8000, 0, 0.1);
    t_ok(_w.x < 184.1, $"very fast against a wall: {_w.x}");
    // no room
    var _lift = trenchbroom_find(_level, "lift")[0];
    _w = new TrenchBroomWalker(_level, 64, 236, 0);
    trenchbroom_entity_move(_lift, 64, -129, 0);
    t_go(_w, 0, 0, 0.1);
    t_ok(_w.stuck || _w.y != 236 || _w.x != 64 || _w.z > 1, "a lift moves in where it stands");
    trenchbroom_free(_level);
}

function t_broken()
{
    var _b = buffer_load("test/things.map"), _text = buffer_read(_b, buffer_text), _n = string_byte_length(_text), _made = 0, _level;
    // texture names that are not proper text never reach a file call: Android ends the game there (Pixel 9, 2026-12-22)
    var _bad = buffer_create(8, buffer_grow, 1);
    buffer_write(_bad, buffer_u8, 0xFF); buffer_write(_bad, buffer_u8, 0xC3); buffer_write(_bad, buffer_u8, 0xE9); buffer_write(_bad, buffer_u8, 0xED); buffer_write(_bad, buffer_u8, 0xA0);
    buffer_write(_bad, buffer_u8, 0xF0); buffer_write(_bad, buffer_u8, 0x9F); buffer_write(_bad, buffer_u8, 0x98); buffer_write(_bad, buffer_u8, 0x80); buffer_write(_bad, buffer_u8, 0);
    var _bytes = []; for (var _i = 0; _i < 9; _i++) { buffer_seek(_bad, buffer_seek_start, _i); array_push(_bytes, buffer_read(_bad, buffer_string)); }
    buffer_delete(_bad);
    t_ok(__trenchbroom_name_ok("tools/trigger") && __trenchbroom_name_ok("demo/caf\u00E9") && __trenchbroom_name_ok("\u65E5\u672C") && __trenchbroom_name_ok(""), "proper names pass");
    // a browser turns wrong bytes into U+FFFD, a proper letter: there only the control character is wrong
    var _web = os_browser != browser_not_a_browser;
    t_ok((_web || (!__trenchbroom_name_ok("tri" + _bytes[0]) && !__trenchbroom_name_ok(_bytes[2]) && !__trenchbroom_name_ok(_bytes[3]) && !__trenchbroom_name_ok(_bytes[5])
        && !__trenchbroom_name_ok("\u00E9" + _bytes[2]))) && !__trenchbroom_name_ok("a" + chr(9)), "0xFF, Latin-1, half letters, surrogates, 4-byte letters and controls are refused");
    var _m = buffer_create(buffer_get_size(_b), buffer_fixed, 1), _at = string_pos("demo/brick", _text) + 5;
    buffer_copy(_b, 0, buffer_get_size(_b), _m, 0);
    buffer_poke(_m, _at, buffer_u8, 0xFF); buffer_poke(_m, _at + 1, buffer_u8, 0xFF);
    _level = trenchbroom_load_buffer(_m);
    buffer_delete(_m);
    var _missing = false; if (_level != undefined) for (var _i = 0; _i < array_length(_level.textures); _i++) if (!__trenchbroom_name_ok(_level.textures[_i].name)) _missing = _level.textures[_i].missing;
    t_ok(_level != undefined && (_missing || _web), "a level with a damaged texture name loads, and that texture is only missing");
    if (_level != undefined) trenchbroom_free(_level);
    // cut off at many places
    for (var _i = 1; _i <= 40; _i++)
    {
        _level = trenchbroom_load_string(string_copy(_text, 1, _n * _i div 41));
        if (_level != undefined) { _made++; trenchbroom_free(_level); }
    }
    t_ok(_made > 20, $"{_made} of 40 cut files still give a level");
    // wrong bytes at many places
    random_set_seed(11);
    for (var _i = 0; _i < 60; _i++)
    {
        var _c = buffer_create(_n, buffer_fixed, 1);
        buffer_copy(_b, 0, _n, _c, 0);
        repeat (1 + _i * 2) { var _place = irandom(_n - 1); buffer_poke(_c, _place, buffer_u8, 32 + irandom(94)); }
        _level = trenchbroom_load_buffer(_c);
        if (_level != undefined)
        {
            trenchbroom_spawn(_level);
            trenchbroom_despawn(_level);
            trenchbroom_free(_level);
        }
        buffer_delete(_c);
    }
    t_ok(true, "wrong bytes");
    buffer_delete(_b);
    var _bad = ["", "hello", "}", "{ \"a\"", "<html>", "// nothing", "{{{{{{", "\"\"", chr(0)];
    for (var _i = 0; _i < array_length(_bad); _i++)
    {
        _level = trenchbroom_load_string(_bad[_i]);
        if (_level != undefined) trenchbroom_free(_level);
        else t_ok(trenchbroom_last_error() != "", "says what is wrong");
    }
    t_ok(trenchbroom_load("no_such_file.map") == undefined && string_pos("no_such_file", trenchbroom_last_error()) > 0, "no such file");
    t_ok(trenchbroom_load("") == undefined && trenchbroom_load(undefined) == undefined && trenchbroom_load_string(5) == undefined && trenchbroom_load_buffer(-1) == undefined, "wrong arguments");
    var _head = "{\n\"classname\" \"worldspawn\"\n{\n", _box = ["( 0 0 0 ) ( 0 1 0 ) ( 0 0 1 ) a 0 0 0 1 1", "( 0 0 0 ) ( 0 0 1 ) ( 1 0 0 ) a 0 0 0 1 1", "( 0 0 0 ) ( 1 0 0 ) ( 0 1 0 ) a 0 0 0 1 1", "( 64 64 64 ) ( 64 65 64 ) ( 65 64 64 ) a 0 0 0 1 1", "( 64 64 64 ) ( 65 64 64 ) ( 64 64 65 ) a 0 0 0 1 1", "( 64 64 64 ) ( 64 64 65 ) ( 64 65 64 ) a 0 0 0 1 1"];
    var _all = string_join_ext("\n", _box), _try = [
        ["whole", _all, 1, 64 * 64 * 64], ["one side missing", string_join_ext("\n", _box, 1), 0, 0], ["a side twice", _all + "\n" + _box[0], 1, 262144], ["a side without a plane", _all + "\n( 0 0 0 ) ( 0 0 0 ) ( 0 0 0 ) a 0 0 0 1 1", 0, 0],
        ["no inside", _all + "\n( -5 0 0 ) ( -5 0 1 ) ( -5 1 0 ) a 0 0 0 1 1", 0, 0], ["a side that cuts nothing", _all + "\n( 99 0 0 ) ( 99 0 1 ) ( 99 1 0 ) a 0 0 0 1 1", 1, 262144],
        ["scale 0", string_replace_all(_all, " 1 1", " 0 0"), 1, 262144], ["all in one line", string_replace_all(_all, "\n", " "), 1, 262144], ["tabs and no spaces", string_replace_all(string_replace_all(_all, " ) ( ", ")("), " a ", "\ta\t"), 1, 262144],
        ["a name in quotes", string_replace_all(_all, " a ", " \"two words\" "), 1, 262144], ["a name with a bracket", string_replace_all(_all, " a ", " {fence "), 1, 262144], ["a comment behind", string_replace_all(_all, "1 1\n", "1 1 // why\n"), 1, 262144],
        ["words instead of numbers", string_replace_all(_all, "64", "x"), 0, 0], ["very large numbers", string_replace_all(_all, "64", "1e30"), 0, 0], ["not a number", string_replace_all(_all, "64", "nan"), 0, 0], ["flags", string_replace_all(_all + "\n", "1 1\n", "1 1 1 16 5\n"), 1, 262144]];
    for (var _i = 0; _i < array_length(_try); _i++)
    {
        var _t = _try[_i];
        _level = trenchbroom_load_string(_head + _t[1] + "\n}\n}\n");
        if (!t_ok(_level != undefined, _t[0])) continue;
        t_ok(array_length(_level.brushes) == _t[2] && (_t[2] == 0 || abs(t_measure(_level.brushes[0])[0] - _t[3]) < 0.01), $"{_t[0]}: {array_length(_level.brushes)} brushes, {_level.warnings}");
        t_ok(_t[2] == 1 || array_length(_level.warnings) > 0, _t[0] + ": a warning");
        if (_t[0] == "flags") { var _f = _level.brushes[0].faces[0]; t_ok(_f.contents == 1 && _f.surface == 16 && _f.value == 5, "contents, surface and value"); }
        if (_t[0] == "a name with a bracket") t_ok(_level.textures[0].name == "{fence", "its name");
        trenchbroom_free(_level);
    }
    _level = trenchbroom_load_string("{\n\"a\" \"b\"\n}");
    t_ok(_level != undefined && array_length(_level.entities) == 2, "no world");
    t_ok(trenchbroom_ray(_level, 0, 0, 0, 100, 0, 0) == undefined && !trenchbroom_light(_level), "an empty level: rays and light");
    var _w = new TrenchBroomWalker(_level, 0, 0, 0);
    _w.move(10, 0, 0.1);
    t_ok(_w.z < 0 && !_w.on_ground, "and walking: it falls");
    var _s = t_view(_level, 0, 0, 0, 0, 0, 32, 32);
    surface_free(_s);
    trenchbroom_free(_level);
    trenchbroom_draw(_level);
    t_ok(!trenchbroom_light(_level) && trenchbroom_save_buffer(_level) == undefined, "a level that was freed");
    _level = trenchbroom_load_string(_head + _all + "\n}\n}", { scale: 0 });
    t_ok(_level == undefined, "scale 0");
    trenchbroom_free(undefined);
    // a name as long as a file
    _level = trenchbroom_load_string("{\n\"" + string_repeat("x", 20000) + "\" \"" + string_repeat("y", 50000) + "\"\n\"classname\" \"obj_tb_thing\"\n}");
    t_ok(_level != undefined && string_length(_level.entities[1].values[0]) == 50000, "long texts");
    trenchbroom_spawn(_level);
    trenchbroom_despawn(_level);
    trenchbroom_free(_level);
}

/// A level of many rooms, as text
function t_town(_rooms)
{
    var _b = buffer_create(1000000, buffer_grow, 1), _side = ceil(sqrt(_rooms)), _count = 0;
    buffer_write(_b, buffer_text, "{\n\"classname\" \"worldspawn\"\n\"_sunlight\" \"200\"\n");
    var _box = function(_b, _x1, _y1, _z1, _x2, _y2, _z2, _t)
    {
        buffer_write(_b, buffer_text, $"\{\n( {_x1} {_y1} {_z1} ) ( {_x1} {_y1 + 1} {_z1} ) ( {_x1} {_y1} {_z1 + 1} ) {_t} [ 0 1 0 0 ] [ 0 0 -1 0 ] 0 1 1\n( {_x1} {_y1} {_z1} ) ( {_x1} {_y1} {_z1 + 1} ) ( {_x1 + 1} {_y1} {_z1} ) {_t} [ 1 0 0 0 ] [ 0 0 -1 0 ] 0 1 1\n"
            + $"( {_x1} {_y1} {_z1} ) ( {_x1 + 1} {_y1} {_z1} ) ( {_x1} {_y1 + 1} {_z1} ) {_t} [ 1 0 0 0 ] [ 0 -1 0 0 ] 0 1 1\n( {_x2} {_y2} {_z2} ) ( {_x2} {_y2 + 1} {_z2} ) ( {_x2 + 1} {_y2} {_z2} ) {_t} [ 1 0 0 0 ] [ 0 -1 0 0 ] 0 1 1\n"
            + $"( {_x2} {_y2} {_z2} ) ( {_x2 + 1} {_y2} {_z2} ) ( {_x2} {_y2} {_z2 + 1} ) {_t} [ 1 0 0 0 ] [ 0 0 -1 0 ] 0 1 1\n( {_x2} {_y2} {_z2} ) ( {_x2} {_y2} {_z2 + 1} ) ( {_x2} {_y2 + 1} {_z2} ) {_t} [ 0 1 0 0 ] [ 0 0 -1 0 ] 0 1 1\n\}\n");
    };
    for (var _i = 0; _i < _rooms; _i++)
    {
        var _x = (_i mod _side) * 320, _y = (_i div _side) * 320;
        _box(_b, _x, _y, -16, _x + 320, _y + 320, 0, "demo/tiles");
        _box(_b, _x, _y, 160, _x + 320, _y + 320, 176, "demo/concrete");
        for (var _k = 0; _k < 2; _k++)
        {
            // walls with a door in them
            var _along = _k == 0;
            if (_along) { _box(_b, _x, _y, 0, _x + 16, _y + 128, 160, "demo/brick"); _box(_b, _x, _y + 192, 0, _x + 16, _y + 320, 160, "demo/brick"); _box(_b, _x, _y + 128, 112, _x + 16, _y + 192, 160, "demo/brick"); }
            else { _box(_b, _x + 16, _y, 0, _x + 128, _y + 16, 160, "demo/brick"); _box(_b, _x + 192, _y, 0, _x + 320, _y + 16, 160, "demo/brick"); _box(_b, _x + 128, _y, 112, _x + 192, _y + 16, 160, "demo/brick"); }
        }
        for (var _k = 0; _k < 4; _k++) _box(_b, _x + 200, _y + 200 + _k * 24, 0, _x + 264, _y + 224 + _k * 24, 12 * (_k + 1), "demo/wood");
        _count += 12;
    }
    buffer_write(_b, buffer_text, "}\n");
    for (var _i = 0; _i < _rooms; _i += 8) buffer_write(_b, buffer_text, $"\{\n\"classname\" \"light\"\n\"origin\" \"{(_i mod _side) * 320 + 160} {(_i div _side) * 320 + 160} 130\"\n\"light\" \"300\"\n\}\n");
    buffer_resize(_b, buffer_tell(_b));
    return [_b, _count];
}

function t_large()
{
    var _rooms = os_browser == browser_not_a_browser && !demo_is_phone() ? 250 : 80, _town = t_town(_rooms), _t = get_timer(), _level = trenchbroom_load_buffer(_town[0]), _all = (get_timer() - _t) / 1000;
    if (!t_ok(_level != undefined, trenchbroom_last_error())) exit;
    var _m = _level.timing, _s = _level.stats;
    t_ok(_s.brushes == _town[1], $"{_s.brushes} brushes of {_town[1]}");
    t_log($"INFO {_s.brushes} brushes, {buffer_get_size(_town[0]) div 1024} KB of text, {_s.faces} sides, {_s.hidden} hidden, {_s.triangles} triangles: {round(_all)} ms (text {round(_m.read)}, shapes {round(_m.shapes)}, hiding {round(_m.hidden)}, light places {round(_m.light)}, meshes {round(_m.meshes)})");
    buffer_delete(_town[0]);
    _t = get_timer();
    t_ok(trenchbroom_light(_level), "its light");
    t_log($"INFO its light: {round((get_timer() - _t) / 1000)} ms on the processor's side, {array_length(_level.lights)} lamps, picture {_level.light_size}, unit {_level.light_unit}");
    var _f = t_view(_level, 160, -160, 60, -40, -5);
    surface_free(_f);
    // collision
    var _w = new TrenchBroomWalker(_level, 100, -100, 0);
    _t = get_timer();
    for (var _i = 0; _i < 300; _i++) _w.move(150 * dsin(_i * 3), 150 * dcos(_i * 2), 1 / 60);
    t_log($"INFO a step of a walker: {round((get_timer() - _t) / 300)} microseconds");
    _t = get_timer();
    for (var _i = 0; _i < 300; _i++) trenchbroom_ray(_level, 100, -100, 60, 100 + 900 * dcos(_i), -100 + 900 * dsin(_i), 40);
    t_log($"INFO a ray of 900 units: {round((get_timer() - _t) / 300)} microseconds");
    // the compact file
    _t = get_timer();
    var _c = trenchbroom_save_buffer(_level);
    if (t_ok(_c != undefined, trenchbroom_last_error()))
    {
        t_log($"INFO compact file: {buffer_get_size(_c) div 1024} KB, written in {round((get_timer() - _t) / 1000)} ms");
        _t = get_timer();
        var _l = trenchbroom_load_buffer(_c);
        t_ok(_l != undefined && _l.stats.triangles == _s.triangles && array_length(_l.brushes) == array_length(_level.brushes), "and read again");
        t_log($"INFO and read in {round((get_timer() - _t) / 1000)} ms");
        if (_l != undefined) trenchbroom_free(_l);
        buffer_delete(_c);
    }
    trenchbroom_free(_level);
}

function t_compact()
{
    var _a = trenchbroom_load("test/things.map", { fgd: "test/things.fgd" }), _b = trenchbroom_save_buffer(_a), _c = trenchbroom_load_buffer(_b);
    if (!t_ok(_c != undefined, trenchbroom_last_error())) exit;
    var _same = array_length(_a.entities) == array_length(_c.entities) && array_length(_a.brushes) == array_length(_c.brushes) && array_length(_a.textures) == array_length(_c.textures) && _a.light_size == _c.light_size && _a.x2 == _c.x2 && _a.map_format == _c.map_format;
    t_ok(_same, "the same numbers of things");
    for (var _i = 0; _i < array_length(_a.entities); _i++)
    {
        var _e = _a.entities[_i], _f = _c.entities[_i];
        t_ok(array_equals(_e.names, _f.names) && array_equals(_e.values, _f.values) && _e.x == _f.x && _e.angle == _f.angle && _e.solid == _f.solid && array_equals(_e.brushes, _f.brushes) && _e.group_name == _f.group_name && array_length(_e.meshes) == array_length(_f.meshes), $"entity {_i}");
        for (var _k = 0; _k < array_length(_e.meshes); _k++)
        {
            var _m = _e.meshes[_k], _n = _f.meshes[_k], _bad = 0;
            for (var _j = 0; _j < _m.count * 44; _j += 4) if (real(buffer_peek(_m.buffer, _m.offset + _j, buffer_u32)) != real(buffer_peek(_n.buffer, _n.offset + _j, buffer_u32))) _bad++;
            t_ok(_m.count == _n.count && _bad == 0 && _a.textures[_m.texture].name == _c.textures[_n.texture].name, $"triangles of entity {_i}: {_bad} differ");
        }
    }
    for (var _i = 0; _i < array_length(_a.brushes); _i++) t_ok(_a.brushes[_i].solid == _c.brushes[_i].solid && _a.brushes[_i].layer_name == _c.brushes[_i].layer_name && abs(t_measure(_a.brushes[_i])[0] - t_measure(_c.brushes[_i])[0]) < 0.1, $"brush {_i}");
    trenchbroom_spawn(_c);
    t_ok(is_string(trenchbroom_find(_c, "one")[0].instance.count), "kinds of values stay");
    trenchbroom_despawn(_c);
    var _s = t_view(_a, 100, 200, 120, 60, -20), _t = t_view(_c, 100, 200, 120, 60, -20), _far = 0;
    for (var _i = 0; _i < 300; _i++) _far = max(_far, abs(t_light(_s, (_i * 37) mod 320, (_i * 53) mod 240) - t_light(_t, (_i * 37) mod 320, (_i * 53) mod 240)));
    t_ok(_far <= 3, $"it looks the same: {_far}");
    t_picture(_t, "compact");
    surface_free(_s);
    surface_free(_t);
    trenchbroom_free(_c);
    // without light: worked out after loading
    var _d = trenchbroom_save_buffer(_a, false);
    _c = trenchbroom_load_buffer(_d);
    t_ok(_c != undefined && buffer_get_size(_d) != buffer_get_size(_b) && trenchbroom_light(_c), "without the light picture");
    if (_c != undefined) trenchbroom_free(_c);
    // broken ones
    var _size = buffer_get_size(_b), _n = 0;
    random_set_seed(3);
    for (var _i = 0; _i < 40; _i++)
    {
        var _cut = _i < 12 ? max(4, _size * _i div 12) : _size, _x = buffer_create(_cut, buffer_fixed, 1);
        buffer_copy(_b, 0, _cut, _x, 0);
        if (_i >= 12) repeat (3) { var _place = 8 + irandom(_cut - 9), _with = irandom(255); buffer_poke(_x, _place, buffer_u8, _with); }
        _c = trenchbroom_load_buffer(_x);
        if (_c == undefined) _n++;
        else trenchbroom_free(_c);
        buffer_delete(_x);
    }
    t_ok(_n == 40, $"{_n} of 40 damaged files are refused");
    // damage inside, with sums that fit: whatever comes out, it must end
    var _pack = real(buffer_peek(_d, 8, buffer_u32)), _part = buffer_create(_pack, buffer_fixed, 1), _tried = 0;
    buffer_copy(_d, 28, _pack, _part, 0);
    for (var _i = 0; _i < 60; _i++)
    {
        var _in = buffer_decompress(_part), _used = real(buffer_peek(_d, 12, buffer_u32)), _spot = irandom(min(_used - 9, 4000));
        // a large number, a small one or nothing at all somewhere
        for (var _k = 0; _k < 4; _k++) buffer_poke(_in, _spot + _k, buffer_u8, _i mod 3 == 0 ? 255 : (_i mod 3 == 1 ? irandom(255) : 0));
        var _again = buffer_compress(_in, 0, _used), _long = buffer_get_size(_again), _x = buffer_create(28 + _long, buffer_fixed, 1);
        buffer_write(_x, buffer_u32, __TRENCHBROOM_MAGIC);
        buffer_write(_x, buffer_u32, __TRENCHBROOM_FORMAT);
        buffer_write(_x, buffer_u32, _long);
        buffer_write(_x, buffer_u32, _used);
        buffer_write(_x, buffer_u32, 0);
        buffer_write(_x, buffer_u32, 0);
        buffer_copy(_again, 0, _long, _x, 28);
        buffer_poke(_x, 24, buffer_u32, __trenchbroom_sum(_x));
        _c = trenchbroom_load_buffer(_x);
        if (_c != undefined) trenchbroom_free(_c);
        _tried++;
        buffer_delete(_in);
        buffer_delete(_again);
        buffer_delete(_x);
    }
    buffer_delete(_part);
    t_ok(_tried == 60, "damage inside ends");
    // a file
    if (os_browser == browser_not_a_browser)
    {
        t_ok(trenchbroom_save(_a, "gmtrenchbroom_autotest_level.tbl") && trenchbroom_load("gmtrenchbroom_autotest_level.tbl") != undefined, "a file");
        file_delete("gmtrenchbroom_autotest_level.tbl");
    }
    buffer_delete(_b);
    buffer_delete(_d);
    trenchbroom_free(_a);
}

/// The test picture on the sides of a box, seen from each side: is it the right way around and in the right place?
function t_pictures()
{
    for (var _m = 0; _m < 2; _m++)
    {
        var _name = _m == 0 ? "standard" : "valve", _level = t_ready($"test/shapes_{_name}.map", { light: false });
        // the first box: 64 x 96 x 128. From 64 away, 90 degrees wide: 128 units fit in the height
        // each: the eye, direction, pitch, and what is at the middle of the four quarters of the picture around the point looked at
        var _views = [["south", 32, 100, 32, 90, 0], ["north", 32, -196, 32, 270, 0], ["west", -100, -32, 32, 0, 0], ["east", 164, -32, 32, 180, 0], ["top", 32, -32, 228, 90, -89.9]];
        var _want = [["red", "green", "blue", "white"], ["green", "red", "white", "blue"], ["green", "red", "white", "blue"], ["red", "green", "blue", "white"], ["red", "green", "blue", "white"]];
        for (var _i = 0; _i < 5; _i++)
        {
            var _v = _views[_i], _s = t_view(_level, _v[1], _v[2], _v[3], _v[4], _v[5], 256, 256, 40);
            // 100 away: 72.8 units fit into 256 pixels. 22 units to each side of the middle
            var _o = round(22 / (100 * dtan(20)) * 128), _got = [t_color(_s, 128 - _o, 128 - _o), t_color(_s, 128 + _o, 128 - _o), t_color(_s, 128 - _o, 128 + _o), t_color(_s, 128 + _o, 128 + _o)];
            t_ok(array_equals(_got, _want[_i]), $"{_name}, the {_v[0]} side: {_got} instead of {_want[_i]}");
            t_picture(_s, $"{_name}_{_v[0]}");
            surface_free(_s);
        }
        var _s = t_view(_level, 420, 240, 170, 100, -24, 1280, 720);
        t_picture(_s, $"{_name}_row");
        surface_free(_s);
    }
}

function t_lamp()
{
    var _level = trenchbroom_load("test/walk.map"), _s = t_view(_level, 64, 236, 420, 90, -89.9, 512, 512, 90);
    t_ok(_level.light_ready && _level.light_sprite != -1, "there is a light picture");
    // seen from above, north is up: 1 unit of the floor is 256 / 420 pixels. The table (0 to 128 x 172 to 300) is in the middle
    var _k = 256 / 420, _near = t_light(_s, 256 + 125 * _k, 256), _far = t_light(_s, 256 - 300 * _k, 256 - 40 * _k), _behind = t_light(_s, 256 + 250 * _k, 256);
    t_ok(_near > _far * 1.5 && _near > 40, $"brighter near the lamp: {_near}, {_far}");
    t_ok(_behind < 6, $"dark behind the wall: {_behind}");
    t_picture(_s, "light_above");
    surface_free(_s);
    _s = t_view(_level, -110, 236, 40, 0, -12, 512, 384);
    var _under = t_light(_s, 300, 260);
    t_picture(_s, "light_table");
    surface_free(_s);
    var _a = trenchbroom_light_at(_level, 64, 236, 120), _b = trenchbroom_light_at(_level, 64, 236, 20), _c = trenchbroom_light_at(_level, 300, 236, 50);
    t_ok(_a[0] > 0.8 && _b[0] == 0 && _c[0] == 0, $"light at places: on the table {_a[0]}, under it {_b[0]}, behind the wall {_c[0]}");
    t_log($"INFO light of a small level: {round(_level.timing.light)} ms, picture {_level.light_size}");
    trenchbroom_free(_level);
}

function t_house()
{
    var _level = t_ready("levels/house.map");
    if (!t_ok(_level != undefined, trenchbroom_last_error())) exit;
    t_ok(array_length(_level.warnings) == 0, $"warnings: {_level.warnings}");
    var _m = _level.timing;
    t_log($"INFO the demo level: {round(_m.all)} ms (text {round(_m.read)}, shapes {round(_m.shapes)}, hiding {round(_m.hidden)}, meshes {round(_m.meshes)}), {_level.stats}");
    var _v = [[60, -200, 60, -12, -8, "hall"], [470, -336, 190, 215, -18, "landing"], [300, -60, 56, 135, 8, "stairs"], [600, -190, 60, -30, 0, "outside"], [900, 260, 120, 150, -12, "house"], [1150, -40, 150, 200, -35, "pool"]];
    for (var _i = 0; _i < array_length(_v); _i++)
    {
        var _s = t_view(_level, _v[_i][0], _v[_i][1], _v[_i][2], _v[_i][3], _v[_i][4], 1280, 720), _min = 255, _max = 0;
        for (var _k = 0; _k < 64; _k++) { var _l = t_light(_s, 80 + (_k mod 8) * 160, 45 + (_k div 8) * 90); _min = min(_min, _l); _max = max(_max, _l); }
        t_ok(_max - _min > 40, $"the {_v[_i][5]} isn't empty: {_min} to {_max}");
        t_picture(_s, "house_" + _v[_i][5]);
        surface_free(_s);
    }
    var _rays = t_light_rays(_level, 400);
    t_ok(_rays[0] >= 200 && _rays[1] <= _rays[0] * 0.02, $"the light is what rays say: {_rays}");
    // exactly 45 degrees under a lamp, between two of the six sides that the light is worked out in: once there was a bright line
    var _wall = t_view(_level, 120, -200, 80, 180, 0, 256, 256, 60), _line = t_light(_wall, 128, 128), _over = t_light(_wall, 128, 68), _below = t_light(_wall, 128, 188);
    t_ok(_line < max(_over, _below) * 1.25 + 4, $"no line on the wall: {_over}, {_line}, {_below}");
    t_picture(_wall, "house_line");
    surface_free(_wall);
    t_log($"INFO its light: {round(_m.light)} ms, picture {_level.light_size}, {array_length(_level.lights)} lamps and suns");
    for (var _i = 0; _i < array_length(_level.brushes); _i++) t_sum(t_measure(_level.brushes[_i])[0]);
}

/// The level the demo opens with: 1558 brushes in 15,892 triangles, lit by a sun through coloured glass
function t_cathedral()
{
    var _level = t_ready("levels/cathedral.map");
    if (!t_ok(_level != undefined, trenchbroom_last_error())) exit;
    t_ok(array_length(_level.warnings) == 0, $"warnings: {_level.warnings}");
    t_ok(array_length(_level.brushes) == 1558, $"brushes: {array_length(_level.brushes)}");
    var _m = _level.timing;
    t_log($"INFO the cathedral: {round(_m.all)} ms, light {round(_m.light)} ms, {_level.stats}");
    var _s = t_view(_level, 300, 14, 62, 3, 12, 1280, 720), _min = 255, _max = 0;
    for (var _k = 0; _k < 64; _k++) { var _l = t_light(_s, 80 + (_k mod 8) * 160, 45 + (_k div 8) * 90); _min = min(_min, _l); _max = max(_max, _l); }
    t_ok(_max - _min > 40, $"the nave isn't empty: {_min} to {_max}");
    t_picture(_s, "cathedral");
    surface_free(_s);
}

/// The castle: everything of it is there, somebody can walk in when the gate is up and ride to the roof, and it builds itself of all its triangles
function t_castle()
{
    var _level = t_ready("levels/castle.map", { light: false });
    if (!t_ok(_level != undefined, trenchbroom_last_error())) exit;
    t_ok(array_length(_level.warnings) == 0 && array_length(_level.brushes) == 953, $"castle: {array_length(_level.brushes)} brushes, warnings {_level.warnings}");
    trenchbroom_spawn(_level);
    t_ok(instance_number(obj_tb_door) == 1 && instance_number(obj_tb_lift) == 1 && instance_number(obj_tb_button) == 1, "its gate, lift and button");
    var _w = new TrenchBroomWalker(_level, -500, 0, 10), _gate = obj_tb_door.tb_entity, _lift = obj_tb_lift.tb_entity;
    t_go(_w, 190, 0, 4);
    t_ok(_w.x < 10 && _w.x > -40, $"the gate is closed: {_w.x}");
    trenchbroom_entity_move(_gate, 0, 0, 190);
    t_go(_w, 190, 0, 1.5);
    t_ok(_w.x > 150, $"the gate is open: {_w.x}");
    _w.y = -100;
    t_go(_w, 190, 0, 1.6);
    _w.y = 0;
    t_go(_w, 190, 0, (880 - _w.x) / 190);
    t_ok(abs(_w.x - 880) < 12 && _w.on_ground && _w.ground == _lift, $"on the lift: {_w.x} {_w.z}");
    for (var _i = 1; _i <= 240; _i++) { trenchbroom_entity_move(_lift, 0, 0, _i * 432 / 240); _w.move(0, 0, 1 / 60); }
    t_ok(_w.z > 430, $"on the roof: {_w.z}");
    trenchbroom_entity_move(_gate, 0, 0, 0);
    trenchbroom_entity_move(_lift, 0, 0, 0);
    var _b = new DemoBuild(_level, 4), _have = 0, _want = 0, _n = 0;
    for (var _i = 0; _i < array_length(_b.meshes); _i++) _have += vertex_get_number(_b.meshes[_i].vertices);
    for (var _i = 0; _i < array_length(_level.entities); _i++) for (var _k = 0; _k < array_length(_level.entities[_i].meshes); _k++) _want += _level.entities[_i].meshes[_k].count;
    t_ok(_have == _want && _have > 10000, $"it builds itself of {_have} corners, the level has {_want}");
    // when all blocks are in their places the two pictures are the same shapes
    var _s = [];
    for (var _i = 0; _i < 3; _i++)
    {
        _s[_i] = surface_create(320, 180);
        surface_set_target(_s[_i]);
        draw_clear(c_black);
        trenchbroom_camera(-760, 420, 300, point_direction(-760, 420, 420, 0), -8, 74);
        _b.clock = _i == 0 ? 0 : 100;
        if (_i < 2) _b.draw(1); else trenchbroom_draw(_level, 1);
        surface_reset_target();
        t_picture(_s[_i], "castle_build_" + string(_i));
    }
    var _same = 0, _far = 0;
    for (var _i = 0; _i < 800; _i++)
    {
        var _x = (_i mod 40) * 8 + 4, _y = (_i div 40) * 9 + 4, _a = t_light(_s[1], _x, _y), _c = t_light(_s[2], _x, _y);
        if ((_a > 6) == (_c > 6)) _same++;
        if ((t_light(_s[0], _x, _y) > 6) != (_c > 6)) _far++;
    }
    t_ok(_same >= 790, $"the built level looks like the level: {_same} of 800 places");
    t_ok(_far > 40, $"and before it is built it doesn't: {_far}");
    for (var _i = 0; _i < 3; _i++) surface_free(_s[_i]);
    _b.clean();
    trenchbroom_despawn(_level);
    trenchbroom_free(_level);
}

/// The forge: golems with all their parts, and stones that carry somebody over the lava
function t_forge()
{
    var _level = trenchbroom_load("levels/forge.map", { light: false });
    if (!t_ok(_level != undefined, trenchbroom_last_error())) exit;
    t_ok(array_length(_level.warnings) == 0 && array_length(_level.brushes) == 689, $"forge: {array_length(_level.brushes)} brushes, warnings {_level.warnings}");
    trenchbroom_spawn(_level);
    var _all = true;
    with (obj_tb_golem) if (array_length(parts) != 5) _all = false;
    t_ok(instance_number(obj_tb_golem) == 9 && instance_number(obj_tb_golem_part) == 45 && _all, $"{instance_number(obj_tb_golem)} golems of {instance_number(obj_tb_golem_part)} parts");
    with (obj_tb_golem) if (targetname == "king")
    {
        // moved and turned half around: the head goes with the body
        x -= 300;
        facing += 180;
        pose(0);
        for (var _i = 0; _i < 5; _i++) if (parts[_i].part == "head") t_ok(abs(parts[_i].tb_entity.move_x + 300) < 1, $"the head went along: {parts[_i].tb_entity.move_x}");
    }
    with (obj_tb_platform)
    {
        if (abs(tb_entity.x - 465) > 3) continue;
        var _w = new TrenchBroomWalker(_level, 465, 0, 2), _y = 0;
        repeat (50) { clock += 1 / 60; trenchbroom_entity_move(tb_entity, 0, -far_y * dsin(clock / seconds * 360), 0); _w.move(0, 0, 1 / 60); _y = max(_y, abs(_w.y)); }
        t_ok(_y > 50 && _w.on_ground && _w.ground == tb_entity, $"a stone carries: {_y}");
    }
    trenchbroom_despawn(_level);
    trenchbroom_free(_level);
}

/// The light picture against rays from the same places to every lamp. Places near the edge of a shadow don't count
function t_light_rays(_level, _many)
{
    var _size = _level.light_size, _f = surface_create(_size, _size), _b = buffer_create(_size * _size * 4, buffer_fixed, 1), _lights = _level.lights, _base = __trenchbroom_minlight(_level);
    surface_set_target(_f);
    draw_clear_alpha(c_black, 1);
    gpu_set_blendenable(false);
    draw_sprite(_level.light_sprite, 0, 0, 0);
    gpu_set_blendenable(true);
    surface_reset_target();
    buffer_get_surface(_b, _f, 0);
    surface_free(_f);
    var _tried = 0, _bad = 0, _worst = 0, _where = "";
    random_set_seed(11);
    for (var _t = 0; _t < _many * 4 && _tried < _many; _t++)
    {
        var _brush = _level.brushes[irandom(array_length(_level.brushes) - 1)], _face = _brush.faces[irandom(array_length(_brush.faces) - 1)], _r = _face.place;
        if (_brush.entity != 0 || _r == undefined || _face.hidden) continue;
        // a place on the side: between its corners
        var _p = _face.points, _n = array_length(_p) div 3, _j = irandom(_n - 1), _w = [0, 0, 0], _part = random_range(0.05, 0.9);
        for (var _c = 0; _c < 3; _c++)
        {
            for (var _k = 0; _k < _n; _k++) _w[_c] += _p[_k * 3 + _c] / _n;
            _w[_c] += (_p[_j * 3 + _c] - _w[_c]) * _part;
        }
        var _u = floor(_w[_r[4]] / _r[6] - _r[7] + _r[0] + 1.5), _v = floor(_w[_r[5]] / _r[6] - _r[8] + _r[1] + 1.5), _sum = [_base[0], _base[1], _base[2]], _sure = true;
        // the middle of that pixel, on the side
        var _a = _r[4], _c2 = _r[5], _z2 = 3 - _a - _c2, _nn = [_face.nx, _face.ny, _face.nz], _d = _nn[0] * _p[0] + _nn[1] * _p[1] + _nn[2] * _p[2];
        _w[_a] = (_u - 1 - _r[0] + _r[7]) * _r[6];
        _w[_c2] = (_v - 1 - _r[1] + _r[8]) * _r[6];
        _w[_z2] = (_d - _nn[_a] * _w[_a] - _nn[_c2] * _w[_c2]) / _nn[_z2];
        for (var _k = 0; _k < _n; _k++)
        {
            // pixels over the edge show the nearest place on the side
            var _q = (_k + 1) mod _n, _ex = _p[_q * 3] - _p[_k * 3], _ey = _p[_q * 3 + 1] - _p[_k * 3 + 1], _ez = _p[_q * 3 + 2] - _p[_k * 3 + 2], _mx = _w[0] - _p[_k * 3], _my = _w[1] - _p[_k * 3 + 1], _mz = _w[2] - _p[_k * 3 + 2];
            var _in = (_ey * _mz - _ez * _my) * _nn[0] + (_ez * _mx - _ex * _mz) * _nn[1] + (_ex * _my - _ey * _mx) * _nn[2], _il = (_ey * (_p[((_k + 2) mod _n) * 3 + 2] - _p[_k * 3 + 2]) - _ez * (_p[((_k + 2) mod _n) * 3 + 1] - _p[_k * 3 + 1])) * _nn[0] + (_ez * (_p[((_k + 2) mod _n) * 3] - _p[_k * 3]) - _ex * (_p[((_k + 2) mod _n) * 3 + 2] - _p[_k * 3 + 2])) * _nn[1] + (_ex * (_p[((_k + 2) mod _n) * 3 + 1] - _p[_k * 3 + 1]) - _ey * (_p[((_k + 2) mod _n) * 3] - _p[_k * 3])) * _nn[2];
            if (_in * sign(_il) < 0) _sure = false;
        }
        for (var _i = 0; _i < array_length(_lights) && _sure; _i++)
        {
            var _l = _lights[_i], _dx = _l.dx, _dy = _l.dy, _dz = _l.dz, _far = 3000, _bright = _l.power;
            if (_l.kind < 2)
            {
                _dx = _w[0] - _l.x; _dy = _w[1] - _l.y; _dz = _w[2] - _l.z;
                _far = max(1, point_distance_3d(0, 0, 0, _dx, _dy, _dz));
                _dx /= _far; _dy /= _far; _dz /= _far;
                _bright = max(0, _l.power - _far) / 255;
                if (_l.kind == 1) _bright *= clamp((_dx * _l.dx + _dy * _l.dy + _dz * _l.dz - _l.outer) / (_l.inner - _l.outer), 0, 1);
            }
            var _slope = -(_dx * _face.nx + _dy * _face.ny + _dz * _face.nz);
            if (_slope <= 0 || _bright <= 0) continue;
            if (_slope < 0.06) { _sure = false; break; }
            var _seen = 0, _rays = _l.kind == 3 ? 1 : 7;
            for (var _k = 0; _k < _rays; _k++)
            {
                var _o = _k == 0 ? 0 : 7, _ox = _w[0] + _face.nx * 1.5 + (_k == 1 ? _o : (_k == 2 ? -_o : 0)) * (1 - abs(_face.nx)), _oy = _w[1] + _face.ny * 1.5 + (_k == 3 ? _o : (_k == 4 ? -_o : 0)) * (1 - abs(_face.ny)), _oz = _w[2] + _face.nz * 1.5 + (_k == 5 ? _o : (_k == 6 ? -_o : 0)) * (1 - abs(_face.nz));
                if (!__trenchbroom_blocked(_level, _ox, _oy, _oz, _ox - _dx * (_far - 2), _oy - _dy * (_far - 2), _oz - _dz * (_far - 2))) _seen++;
            }
            if (_seen != 0 && _seen != _rays) _sure = false;
            if (_seen == 0) continue;
            _bright *= 0.5 + 0.5 * _slope;
            _sum[0] += _bright * _l.red;
            _sum[1] += _bright * _l.green;
            _sum[2] += _bright * _l.blue;
        }
        if (!_sure) continue;
        _tried++;
        var _off = 0;
        for (var _c = 0; _c < 3; _c++) _off = max(_off, abs(min(2, _sum[_c]) - real(buffer_peek(_b, (_v * _size + _u) * 4 + _c, buffer_u8)) / 127.5));
        if (_off > 0.15)
        {
            _bad++;
            if (_bad <= 6) t_log($"INFO light differs by {_off} at {_w}, normal {_face.nx} {_face.ny} {_face.nz}: rays {_sum}, pixel {_u} {_v} of {_r}");
        }
        _worst = max(_worst, _off);
    }
    buffer_delete(_b);
    t_log($"INFO light against rays: {_bad} of {_tried} places differ, {_worst} at most");
    return [_tried, _bad];
}

function t_reload()
{
    if (os_browser != browser_not_a_browser) { t_ok(!trenchbroom_watch(undefined, undefined, "test/things.map"), "a browser can't watch"); exit; }
    var _b = buffer_load("test/things.map"), _text = buffer_read(_b, buffer_text), _file = "gmtrenchbroom_autotest_live.map";
    buffer_save(_b, _file);
    var _level = trenchbroom_load(_file);
    trenchbroom_spawn(_level);
    var _one = trenchbroom_find(_level, "one")[0].instance, _two = trenchbroom_find(_level, "two")[0].instance;
    trenchbroom_entity_move(trenchbroom_find(_level, "gate")[0], 0, 0, 12);
    t_ok(trenchbroom_watch(_level, function(_l, _ok) { obj_demo_test.reloads += _ok ? 1 : 100; }) && !trenchbroom_watch(_level, undefined, "no_such.map"), "watch");
    trenchbroom_watch(_level, function(_l, _ok) { obj_demo_test.reloads += _ok ? 1 : 100; });
    // one thing moved, one new, one gone
    _text = string_replace(_text, "\"origin\" \"40 20 30\"", "\"origin\" \"41 20 30\"");
    _text = string_replace(_text, "\"classname\" \"no_such_object\"", "\"classname\" \"obj_tb_thing\"");
    var _f = file_text_open_write(_file);
    file_text_write_string(_f, _text);
    file_text_close(_f);
    var _until = current_time + 4000;
    while (obj_demo_test.reloads == 0 && current_time < _until) trenchbroom_update();
    t_ok(obj_demo_test.reloads == 1, $"loaded again once: {obj_demo_test.reloads}");
    var _gate = trenchbroom_find(_level, "gate")[0], _n = trenchbroom_find(_level, "two")[0];
    t_ok(trenchbroom_find(_level, "one")[0].instance == _one && instance_exists(_one) && _one.tb_entity.level == _level, "what didn't change is the same instance");
    t_ok(!instance_exists(_two) && _n.instance != noone && _n.instance.x == 41 && _one.target == _n.instance, "what changed is new, and others point at the new one");
    t_ok(_gate.move_z == 12 && instance_number(obj_tb_thing) == 3, "a door stays open");
    // broken: the level stays
    _f = file_text_open_write(_file);
    file_text_write_string(_f, "oh no");
    file_text_close(_f);
    t_ok(!trenchbroom_reload(_level) && _level.valid && array_length(_level.brushes) > 4, "a broken file changes nothing");
    trenchbroom_despawn(_level);
    trenchbroom_free(_level);
    trenchbroom_update();
    buffer_delete(_b);
    file_delete(_file);
}

function t_config()
{
    var _list = [{ name: "obj_door", type: "brush", description: "A \"door\"", properties: [{ name: "height", type: "float", title: "How far", value: "96" }, { name: "kind", type: "choices", value: "1", choices: [["0", "Wood"], ["1", "Iron"]] }, { name: "spawnflags", type: "flags", choices: [[1, "Locked", true], [2, "Loud"]] }] },
        { name: "obj_frog", color: [0, 1, 0], size: [-8, -8, 0, 8, 8, 16], properties: [{ name: "lives_left", type: "integer", value: "3" }, { name: "look", type: "string", title: "look (GameMaker asset)", value: "spr_frog" }] }];
    var _text = trenchbroom_fgd_text(_list), _file = "gmtrenchbroom_autotest_list.fgd", _b = buffer_create(1024, buffer_grow, 1);
    t_ok(string_pos("@SolidClass base(Entity, Shape) color(102 204 255) = obj_door : \"A 'door'\"", _text) > 0 && string_pos("size(-8 -8 0, 8 8 16)", _text) > 0 && string_pos("1 : \"Locked\" : 1", _text) > 0, "the text of the list");
    buffer_write(_b, buffer_text, _text);
    if (os_browser == browser_not_a_browser)
    {
        buffer_save_ext(_b, _file, 0, buffer_tell(_b));
        var _c = trenchbroom_fgd_read(_file), _door = _c[$ "obj_door"], _frog = _c[$ "obj_frog"], _find = function(_a, _n) { for (var _i = 0; _i < array_length(_a); _i++) if (_a[_i][0] == _n) return _a[_i][1]; return ""; };
        t_ok(_find(_door, "height") == "float" && _find(_door, "target") == "target_destination" && _find(_door, "spawnflags") == "flags" && _find(_door, "_solid") == "choices", "read again: the door");
        t_ok(_find(_frog, "lives_left") == "integer" && _find(_frog, "look") == "gamemaker_asset" && _find(_frog, "angle") == "integer" && _c[$ "light_spot"] != undefined, "read again: the frog");
        file_delete(_file);
        var _folder = "gmtrenchbroom_autotest_config";
        t_ok(trenchbroom_config(_folder, "My Game", _list), trenchbroom_last_error());
        t_ok(file_exists(_folder + "/My_Game.fgd") && file_exists(_folder + "/Icon.png") && file_exists(_folder + "/GameConfig.cfg"), "the files of a configuration");
        var _first = trenchbroom_load(_folder + "/initial.map");
        t_ok(_first != undefined && array_length(_first.brushes) == 1 && abs(t_measure(_first.brushes[0])[0] - 512 * 512 * 16) < 1, "the first map of a new level");
        if (_first != undefined) trenchbroom_free(_first);
        directory_destroy(_folder);
    }
    buffer_delete(_b);
    // .yy files
    var _d = __trenchbroom_definition({ name: "tint", varType: 7, value: "$FF0080FF" }), _e = __trenchbroom_definition({ name: "kind", varType: 6, value: "\"iron\"", listItems: ["\"wood\"", "\"iron\""] }), _f = __trenchbroom_definition({ name: "on", varType: 3, value: "True" });
    t_ok(_d.value == "255 128 0" && _e.value == "iron" && _e.choices[0][0] == "wood" && _f.value == "1" && __trenchbroom_definition({ name: "e", varType: 4, value: "room_width" }) == undefined, "Variable Definitions");
    t_ok(trenchbroom_config_project("") == undefined && trenchbroom_fgd_read("nothing.fgd") == undefined, "wrong names");
}

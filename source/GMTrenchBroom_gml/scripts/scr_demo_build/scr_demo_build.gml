// What the demo adds around a level: it builds itself block by block, a sky, the sea or a lake of lava, dust. Not part of GMTrenchBroom:
// copy what you like.

/// Shows a level block by block: from below to above, and away from a place. Takes the triangles that GMTrenchBroom made
function DemoBuild(_level, _seconds = 6, _from_x = undefined, _from_y = undefined) constructor
{
    level = _level;
    seconds = _seconds;
    meshes = [];
    clock = 0;
    fly_time = 0.75;
    blocks = 0;
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_normal();
    vertex_format_add_color();
    vertex_format_add_texcoord();
    vertex_format_add_texcoord();
    vertex_format_add_custom(vertex_type_float4, vertex_usage_texcoord);
    format = vertex_format_end();
    u = {};
    var _names = ["u_build", "u_on", "u_b_rect", "u_b_look", "u_b_fog_color", "u_b_fog"];
    for (var _i = 0; _i < 6; _i++) u[$ _names[_i]] = shader_get_uniform(shd_demo_build, _names[_i]);
    u_light = shader_get_sampler_index(shd_demo_build, "u_b_light");
    var _wide = 1, _z1 = infinity, _z2 = -infinity, _times = [], _e, _b, _i, _k, _f, _v;
    _from_x ??= level.x1;
    _from_y ??= (level.y1 + level.y2) / 2;
    for (_i = 0; _i < array_length(level.brushes); _i++)
    {
        _b = level.brushes[_i];
        _times[_i] = -100;
        if (_b.patch || _b.x2 - _b.x1 > 3000) continue;       // the sea and the ground are there from the start
        blocks++;
        _wide = max(_wide, point_distance((_b.x1 + _b.x2) / 2, (_b.y1 + _b.y2) / 2, _from_x, _from_y));
        _z1 = min(_z1, _b.z1);
        _z2 = max(_z2, _b.z1);
    }
    _z1 = max(_z1, -60);
    var _order = [];
    for (_i = 0; _i < array_length(level.brushes); _i++)
    {
        _b = level.brushes[_i];
        if (_b.patch || _b.x2 - _b.x1 > 3000) continue;
        _times[_i] = clamp(0.5 * power(max(0, _b.z1 - _z1) / max(1, _z2 - _z1), 0.8) + 0.5 * point_distance((_b.x1 + _b.x2) / 2, (_b.y1 + _b.y2) / 2, _from_x, _from_y) / _wide + (frac(_i * 0.618) - 0.5) * 0.08, 0, 1);
        array_push(_order, { brush: _i, key: _times[_i] });
    }
    // about as many blocks in each second
    array_sort(_order, function(_a, _b) { return sign(_a.key - _b.key); });
    for (_i = 0; _i < array_length(_order); _i++) _times[_order[_i].brush] = (seconds - fly_time) * lerp(_order[_i].key, _i / array_length(_order), 0.75);
    // the corners lie in the meshes in the order of the brushes and their sides
    for (_i = 0; _i < array_length(level.entities); _i++)
    {
        _e = level.entities[_i];
        var _place = array_create(array_length(level.textures), 0), _mesh = array_create(array_length(level.textures), undefined), _mine = [];
        for (_k = 0; _k < array_length(_e.meshes); _k++)
        {
            var _m = _e.meshes[_k];
            if (_m.double_sided) continue;
            _mesh[_m.texture] = { texture: _m.texture, entity: _e, from: _m.buffer, at: _m.offset, vertices: vertex_create_buffer() };
            vertex_begin(_mesh[_m.texture].vertices, format);
            array_push(_mine, _mesh[_m.texture]);
        }
        for (_k = 0; _k < array_length(_e.brushes); _k++)
        {
            _b = level.brushes[_e.brushes[_k]];
            if (_b.patch) continue;
            var _cx = (_b.x1 + _b.x2) / 2, _cy = (_b.y1 + _b.y2) / 2, _cz = (_b.z1 + _b.z2) / 2, _at = _times[_e.brushes[_k]];
            for (_f = 0; _f < array_length(_b.faces); _f++)
            {
                var _face = _b.faces[_f];
                if (!_face.shown || _face.hidden) continue;
                var _q = _mesh[_face.texture];
                if (_q == undefined) continue;
                var _n = (array_length(_face.points) div 3 - 2) * 3, _o = _q.at, _s = _q.from, _d = _q.vertices;
                repeat (_n)
                {
                    vertex_position_3d(_d, buffer_peek(_s, _o, buffer_f32), buffer_peek(_s, _o + 4, buffer_f32), buffer_peek(_s, _o + 8, buffer_f32));
                    vertex_normal(_d, buffer_peek(_s, _o + 12, buffer_f32), buffer_peek(_s, _o + 16, buffer_f32), buffer_peek(_s, _o + 20, buffer_f32));
                    vertex_color(_d, c_white, 1);
                    vertex_texcoord(_d, buffer_peek(_s, _o + 28, buffer_f32), buffer_peek(_s, _o + 32, buffer_f32));
                    vertex_texcoord(_d, buffer_peek(_s, _o + 36, buffer_f32), buffer_peek(_s, _o + 40, buffer_f32));
                    vertex_float4(_d, _cx, _cy, _cz, _at);
                    _o += 44;
                }
                _q.at = _o;
            }
        }
        for (_k = 0; _k < array_length(_mine); _k++)
        {
            vertex_end(_mine[_k].vertices);
            if (vertex_get_number(_mine[_k].vertices) > 0) { vertex_freeze(_mine[_k].vertices); array_push(meshes, _mine[_k]); }
            else vertex_delete_buffer(_mine[_k].vertices);
        }
    }

    /// _on: the lamps, 0 to 1
    static draw = function(_on = 1, _bright = 1)
    {
        var _lit = level.light_ready && level.light_sprite != -1, _fog = level.__fog ?? [0, 0, 0, 0, 0], _i, _m, _t, _pass;
        gpu_push_state();
        gpu_set_ztestenable(true);
        gpu_set_zwriteenable(true);
        gpu_set_texfilter(true);
        gpu_set_tex_repeat(true);
        gpu_set_cullmode(cull_noculling);
        shader_set(shd_demo_build);
        shader_set_uniform_f(u.u_build, clock, fly_time, 190, 0);
        shader_set_uniform_f(u.u_on, _on, 1);
        shader_set_uniform_f(u.u_b_fog_color, _fog[0], _fog[1], _fog[2]);
        shader_set_uniform_f(u.u_b_fog, _fog[3], _fog[4]);
        if (_lit) texture_set_stage(u_light, sprite_get_texture(level.light_sprite, 0));
        for (_pass = 0; _pass < 2; _pass++)
        {
            gpu_set_blendenable(_pass == 1);
            gpu_set_zwriteenable(_pass == 0);
            for (_i = 0; _i < array_length(meshes); _i++)
            {
                _m = meshes[_i];
                _t = level.textures[_m.texture];
                if (((_t.flags & TrenchBroomMaterial.SeeThrough) != 0) != (_pass == 1) || _t.sprite == -1) continue;
                var _r = sprite_get_uvs(_t.sprite, 0), _whole = _r[0] < 0.001 && _r[1] < 0.001 && _r[2] > 0.999 && _r[3] > 0.999, _edge = _whole ? 0 : 0.5 / max(1, sprite_get_width(_t.sprite));
                matrix_set(matrix_world, trenchbroom_entity_matrix(_m.entity));
                shader_set_uniform_f(u.u_b_rect, _r[0], _r[1], _r[2] - _r[0], _r[3] - _r[1]);
                shader_set_uniform_f(u.u_b_look, _bright, _t.alpha, (_t.flags & TrenchBroomMaterial.Holes) != 0 ? 0.5 : -1, _lit ? _edge : -1 - _edge);
                vertex_submit(_m.vertices, pr_trianglelist, sprite_get_texture(_t.sprite, 0));
            }
        }
        shader_reset();
        gpu_pop_state();
        matrix_set(matrix_world, matrix_build_identity());
    };
    static done = function() { return clock > seconds + 1; };
    static clean = function()
    {
        for (var _i = 0; _i < array_length(meshes); _i++) vertex_delete_buffer(meshes[_i].vertices);
        meshes = [];
        vertex_format_delete(format);
    };
}

/// A sky and the sea or lava around a level, from the properties of its world: _sky, _sea, _lava
function DemoSky(_level) constructor
{
    level = _level;
    var _w = level.entities[0], _m = trenchbroom_get_numbers(_w, "_sun_mangle", [40, -30, 0]);
    is_sky = trenchbroom_get(_w, "_sky", "0") != "0";
    sea = trenchbroom_get(_w, "_sea") == undefined ? undefined : trenchbroom_get_real(_w, "_sea", 0);
    lava = trenchbroom_get(_w, "_lava") == undefined ? undefined : trenchbroom_get_real(_w, "_lava", 0);
    sun = [-dcos(_m[0]) * dcos(_m[1]), dsin(_m[0]) * dcos(_m[1]), -dsin(_m[1])];
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_custom(vertex_type_float3, vertex_usage_texcoord);
    format = vertex_format_end();
    corners = vertex_create_buffer();
    plane = vertex_create_buffer();
    vertex_begin(plane, format);
    var _p = [[-1, -1], [1, -1], [-1, 1], [1, -1], [1, 1], [-1, 1]], _far = lava != undefined ? 3000 : 14000;
    for (var _i = 0; _i < 6; _i++) { vertex_position_3d(plane, _p[_i][0] * _far, _p[_i][1] * _far, lava ?? (sea ?? 0)); vertex_float3(plane, 0, 0, 0); }
    vertex_end(plane);

    /// After trenchbroom_camera, before the level
    static draw = function(_x, _y, _z, _time)
    {
        gpu_push_state();
        gpu_set_cullmode(cull_noculling);
        gpu_set_blendenable(false);
        if (is_sky)
        {
            static _q = [[-1, -1], [1, -1], [-1, 1], [1, -1], [1, 1], [-1, 1]];
            gpu_set_ztestenable(false);
            gpu_set_zwriteenable(false);
            var _up = demo_surface_up();
            vertex_begin(corners, format);
            for (var _i = 0; _i < 6; _i++)
            {
                var _r = trenchbroom_camera_ray(_q[_i][0] * 0.5 + 0.5, 0.5 - _q[_i][1] * 0.5), _a = trenchbroom_camera_ray(0.5, 0.5), _l = _r[0] * _a[0] + _r[1] * _a[1] + _r[2] * _a[2];
                vertex_position_3d(corners, _q[_i][0], _q[_i][1] * _up, 0);
                vertex_float3(corners, _r[0] / _l, _r[1] / _l, _r[2] / _l);
            }
            vertex_end(corners);
            shader_set(shd_demo_sky);
            shader_set_uniform_f(shader_get_uniform(shd_demo_sky, "u_sun"), sun[0], sun[1], sun[2], _time);
            vertex_submit(corners, pr_trianglelist, -1);
            shader_reset();
        }
        if (sea != undefined || lava != undefined)
        {
            var _f = trenchbroom_get_color(level.entities[0], "_fog_color", c_black);
            gpu_set_ztestenable(true);
            gpu_set_zwriteenable(true);
            matrix_set(matrix_world, matrix_build_identity());
            shader_set(shd_demo_sea);
            shader_set_uniform_f(shader_get_uniform(shd_demo_sea, "u_sun"), sun[0], sun[1], sun[2], _time);
            shader_set_uniform_f(shader_get_uniform(shd_demo_sea, "u_eye"), _x, _y, _z, lava != undefined ? 1 : 0);
            shader_set_uniform_f(shader_get_uniform(shd_demo_sea, "u_haze"), color_get_red(_f) / 255, color_get_green(_f) / 255, color_get_blue(_f) / 255, lava != undefined ? 1 / 3600 : 1 / 9000);
            vertex_submit(plane, pr_trianglelist, -1);
            shader_reset();
        }
        gpu_pop_state();
    };
    static clean = function() { vertex_delete_buffer(corners); vertex_delete_buffer(plane); vertex_format_delete(format); };
}

/// The golems of a level, lit by the lamps where they stand now (trenchbroom_light_at)
function demo_draw_golems(_level, _place)
{
    if (instance_number(obj_tb_golem) == 0) return;
    static _format = undefined;
    if (_format == undefined)
    {
        vertex_format_begin();
        vertex_format_add_position_3d();
        vertex_format_add_normal();
        vertex_format_add_color();
        vertex_format_add_texcoord();
        vertex_format_add_texcoord();
        _format = vertex_format_end();
    }
    static _u_rect = shader_get_uniform(shd_demo_golem, "u_rect");
    static _u_lit = shader_get_uniform(shd_demo_golem, "u_lit");
    static _u_eye = shader_get_uniform(shd_demo_golem, "u_eye");
    var _fog = _level.__fog ?? [0, 0, 0, 0, 0];
    gpu_push_state();
    gpu_set_ztestenable(true);
    gpu_set_zwriteenable(true);
    gpu_set_blendenable(false);
    gpu_set_texfilter(true);
    gpu_set_cullmode(cull_noculling);
    shader_set(shd_demo_golem);
    shader_set_uniform_f(shader_get_uniform(shd_demo_golem, "u_fog_color"), _fog[0], _fog[1], _fog[2]);
    shader_set_uniform_f(shader_get_uniform(shd_demo_golem, "u_fog"), _fog[3], _fog[4]);
    with (obj_tb_golem)
    {
        // where the light is, a few times a second
        if (light == undefined || (awake > wake && --light_wait <= 0))
        {
            var _at = trenchbroom_light_at(_level, x, y, z + 110 * size);
            light ??= _at;
            light_to = _at;
            light_wait = 8;
        }
        for (var _i = 0; _i < 3; _i++) light[_i] = lerp(light[_i], light_to[_i], 0.1);
        shader_set_uniform_f(_u_eye, _place[0], _place[1], _place[2], z);
        for (var _p = -1; _p < array_length(parts); _p++)
        {
            var _e = _p < 0 ? tb_entity : parts[_p].tb_entity;
            _e.shown = false;
            matrix_set(matrix_world, trenchbroom_entity_matrix(_e));
            for (var _k = 0; _k < array_length(_e.meshes); _k++)
            {
                var _m = _e.meshes[_k], _t = _level.textures[_m.texture];
                if (_t.sprite == -1) continue;
                if (_m.vertices == -1) { _m.vertices = vertex_create_buffer_from_buffer_ext(_m.buffer, _format, _m.offset, _m.count); vertex_freeze(_m.vertices); }
                var _r = sprite_get_uvs(_t.sprite, 0);
                shader_set_uniform_f(_u_rect, _r[0], _r[1], _r[2] - _r[0], _r[3] - _r[1]);
                shader_set_uniform_f(_u_lit, light[0], light[1], light[2], _t.name == "demo/eye" ? (awake > wake ? 1 : 0.25) : 0);
                vertex_submit(_m.vertices, pr_trianglelist, sprite_get_texture(_t.sprite, 0));
            }
        }
    }
    shader_reset();
    gpu_pop_state();
    matrix_set(matrix_world, matrix_build_identity());
}

/// Which way up is a surface for a shader that writes its own places? 1 or -1: Direct3D and OpenGL differ
function demo_surface_up()
{
    static _known = 0;
    if (_known != 0) return _known;
    _known = os_browser == browser_not_a_browser && (os_type == os_windows || os_type == os_gdk || os_type == os_xboxseriesxs) ? 1 : -1; // a browser draws with WebGL, on Windows too
    return _known;
}

/// Dust, and round shadows under what walks
function DemoDust() constructor
{
    list = [];
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_colour();
    repeat (3) vertex_format_add_texcoord();
    format = vertex_format_end();
    buffer = vertex_create_buffer();
    seed = 3;
    static roll = function() { seed = (seed * 16807) mod 2147483647; return (seed mod 10000) / 10000; };
    static burst = function(_x, _y, _z, _many, _wide)
    {
        repeat (_many) { var _a = roll() * 360, _v = (0.3 + roll()) * _wide; array_push(list, [_x, _y, _z, dcos(_a) * _v, dsin(_a) * _v, roll() * _wide * 0.5, 0, 0.6 + roll() * 0.8, _wide * (0.35 + roll() * 0.4), roll()]); }
    };
    static step = function(_dt)
    {
        for (var _i = array_length(list) - 1; _i >= 0; _i--)
        {
            var _p = list[_i], _k = exp(-2.6 * _dt);
            _p[6] += _dt;
            if (_p[6] > _p[7]) { array_delete(list, _i, 1); continue; }
            _p[0] += _p[3] * _dt; _p[1] += _p[4] * _dt; _p[2] += (_p[5] + 6) * _dt;
            _p[3] *= _k; _p[4] *= _k; _p[5] *= _k;
        }
    };
    static corner = function(_x, _y, _z, _u, _v, _color, _size, _kind, _a, _b)
    {
        vertex_position_3d(buffer, _x, _y, _z);
        vertex_colour(buffer, _color, 1);
        vertex_texcoord(buffer, _u, _v);
        vertex_texcoord(buffer, _size, _kind);
        vertex_texcoord(buffer, _a, _b);
    };
    static draw = function(_yaw, _pitch, _time, _color)
    {
        static _q = [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]];
        var _i, _k, _any = false;
        vertex_begin(buffer, format);
        with (obj_tb_golem)
        {
            _any = true;
            for (_k = 0; _k < 6; _k++) other.corner(x + (_q[_k][0] - 0.5) * 92 * size, y + (_q[_k][1] - 0.5) * 92 * size, z + 0.7, _q[_k][0], _q[_k][1], c_black, 1, 7, 0, 0.72);
        }
        for (_i = 0; _i < array_length(list); _i++)
        {
            var _p = list[_i], _t = _p[6] / _p[7];
            _any = true;
            for (_k = 0; _k < 6; _k++) corner(_p[0], _p[1], _p[2], _q[_k][0], _q[_k][1], _color, _p[8] * (0.6 + 1.5 * _t), 6, _p[9], 0.5 * (1 - _t));
        }
        vertex_end(buffer);
        if (!_any) return;
        gpu_push_state();
        gpu_set_cullmode(cull_noculling);
        gpu_set_ztestenable(true);
        gpu_set_zwriteenable(false);
        gpu_set_blendenable(true);
        gpu_set_blendmode(bm_normal);
        shader_set(shd_demo_glow);
        shader_set_uniform_f(shader_get_uniform(shd_demo_glow, "u_right"), dsin(_yaw), dcos(_yaw), 0);
        shader_set_uniform_f(shader_get_uniform(shd_demo_glow, "u_up"), -dcos(_yaw) * dsin(_pitch), dsin(_yaw) * dsin(_pitch), dcos(_pitch));
        shader_set_uniform_f(shader_get_uniform(shd_demo_glow, "u_clock"), _time, 1);
        vertex_submit(buffer, pr_trianglelist, -1);
        shader_reset();
        gpu_pop_state();
    };
    static clean = function() { vertex_delete_buffer(buffer); vertex_format_delete(format); };
}

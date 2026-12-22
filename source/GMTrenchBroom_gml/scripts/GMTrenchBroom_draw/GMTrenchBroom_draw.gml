// GMTrenchBroom: pictures, drawing, camera, and light with shadows that the graphics card works out once and keeps in a picture.

/// @ignore The vertex format of all meshes: place, normal, colour, texture place, light place
function __trenchbroom_format()
{
    var _s = __trenchbroom_state();
    if (_s.format == undefined)
    {
        vertex_format_begin();
        vertex_format_add_position_3d();
        vertex_format_add_normal();
        vertex_format_add_color();
        vertex_format_add_texcoord();
        vertex_format_add_texcoord();
        _s.format = vertex_format_end();
        vertex_format_begin();
        vertex_format_add_position_3d();
        vertex_format_add_normal();
        repeat (3) vertex_format_add_custom(vertex_type_float3, vertex_usage_texcoord);
        _s.light_format = vertex_format_end();
        vertex_format_begin();
        vertex_format_add_position_3d();
        _s.cast_format = vertex_format_end();
    }
    return _s;
}

/// @ignore Finds the picture of a texture: from the option "material", a sprite of the game with the last part of its name, or a .png
/// in the folder of the option "textures"
function __trenchbroom_texture_find(_level, _t)
{
    var _parts = string_split(_t.name, "/"), _last = _parts[array_length(_parts) - 1], _folder = _level.options[$ "textures"] ?? "textures";
    if (_t.sprite != -1 && sprite_exists(_t.sprite)) { _t.width = sprite_get_width(_t.sprite); _t.height = sprite_get_height(_t.sprite); }
    else if (!__trenchbroom_name_ok(_t.name)) _t.sprite = -1;   // a name that is not proper text: Android stops the whole game when it reaches a file call
    else if (_last != "" && asset_get_type(_last) == asset_sprite)
    {
        _t.sprite = asset_get_index(_last);
        _t.width = sprite_get_width(_t.sprite);
        _t.height = sprite_get_height(_t.sprite);
    }
    else
    {
        _t.sprite = -1;
        var _file = (_folder == "" ? "" : _folder + "/") + _t.name + ".png";
        // a browser asks its server for each file and the game stands still until the answer: ask once, and not at all when a compact file
        // knows the size
        var _web = os_browser != browser_not_a_browser;
        if (_t.name != "" && string_pos("..", _t.name) == 0 && (_web || file_exists(_file)))
        {
            if (_t.width < 1)
            {
                var _size = __trenchbroom_picture_size(_file, _web);
                _t.width = _size[0];
                _t.height = _size[1];
            }
            if (_t.width > 0 && _t.height > 0)
            {
                _t.sprite = sprite_add(_file, 1, false, false, 0, 0);
                _t.own = _t.sprite != -1;
            }
        }
    }
    if (_t.sprite == -1)
    {
        if (_t.width < 1 || _t.height < 1)
        {
            _t.width = max(1, _level.options[$ "texture_size"] ?? 64);
            _t.height = _t.width;
        }
        _t.missing = true;
        if ((_t.flags & TrenchBroomMaterial.Shown) != 0) _level.__warn($"there is no picture for the texture \"{_t.name}\"");
    }
}

/// @ignore true when a name can safely go to the file system: UTF-8 of 1 to 3 bytes a letter, without control characters. Android passes file
/// names to Java, which ends the game at any other byte (a damaged file, or a .map saved with Latin-1 names). Letters of 4 bytes (emoji) are
/// refused too: Java's form of UTF-8 has none.
function __trenchbroom_name_ok(_name)
{
    var _n = string_byte_length(_name), _i = 1;
    while (_i <= _n)
    {
        var _c = string_byte_at(_name, _i), _more = 0, _low = 0x80, _high = 0xBF;
        if (_c < 0x20 || _c == 0x7F) return false;
        if (_c < 0x80) { _i++; continue; }
        if (_c >= 0xC2 && _c <= 0xDF) _more = 1;
        else if (_c >= 0xE0 && _c <= 0xEF) { _more = 2; if (_c == 0xE0) _low = 0xA0; if (_c == 0xED) _high = 0x9F; }
        else return false;
        if (_i + _more > _n) return false;
        for (var _k = 1; _k <= _more; _k++)
        {
            var _d = string_byte_at(_name, _i + _k);
            if (_d < (_k == 1 ? _low : 0x80) || _d > (_k == 1 ? _high : 0xBF)) return false;
        }
        _i += _more + 1;
    }
    return true;
}

/// @ignore [width, height] of a .png, from the file itself: a browser gives the picture later. [0, 0] when there is none
function __trenchbroom_picture_size(_file, _keep)
{
    static _known = {};
    if (_keep && variable_struct_exists(_known, _file)) return _known[$ _file];
    var _b = -1, _size = [0, 0];
    try { _b = buffer_load(_file); } catch (_e) { _b = -1; }
    if (!is_undefined(_b) && _b >= 0)
    {
        if (buffer_get_size(_b) > 33 && buffer_peek(_b, 0, buffer_u8) == 0x89 && buffer_peek(_b, 1, buffer_u8) == 0x50)
            _size = [buffer_peek(_b, 18, buffer_u8) * 256 + buffer_peek(_b, 19, buffer_u8), buffer_peek(_b, 22, buffer_u8) * 256 + buffer_peek(_b, 23, buffer_u8)];
        buffer_delete(_b);
    }
    if (_keep) _known[$ _file] = _size;
    return _size;
}

/// @ignore Grey squares, for textures without a picture
function __trenchbroom_checker()
{
    var _s = __trenchbroom_state();
    if (_s.checker == -1 || !sprite_exists(_s.checker))
    {
        var _f = surface_create(64, 64);
        surface_set_target(_f);
        draw_clear_alpha(#8C8C96, 1);
        var _c = draw_get_color();
        draw_set_color(#B4B4BE);
        draw_primitive_begin(pr_trianglelist);
        for (var _i = 0; _i < 2; _i++)
        {
            var _o = _i * 32;
            draw_vertex(_o, _o); draw_vertex(_o + 32, _o); draw_vertex(_o, _o + 32);
            draw_vertex(_o + 32, _o); draw_vertex(_o + 32, _o + 32); draw_vertex(_o, _o + 32);
        }
        draw_primitive_end();
        draw_set_color(_c);
        surface_reset_target();
        _s.checker = sprite_create_from_surface(_f, 0, 0, 64, 64, false, false, 0, 0);
        surface_free(_f);
    }
    return _s.checker;
}

/// @func trenchbroom_camera(x, y, z, direction, pitch, [fov], [aspect], [near], [far])
/// @desc Looks from a place: for the Draw event, before trenchbroom_draw. It works the same on every platform; setting the projection
///       yourself with matrix_set is upside down on some of them.
/// @param {Real} x
/// @param {Real} y
/// @param {Real} z
/// @param {Real} direction GameMaker's: 0 is along x, 90 is up in the room
/// @param {Real} pitch degrees up
/// @param {Real} [fov] degrees from the bottom to the top of the picture. Default 70
/// @param {Real} [aspect] width / height. Default: that of the surface that is drawn to
/// @param {Real} [near] default 2
/// @param {Real} [far] default 16000
function trenchbroom_camera(_x, _y, _z, _direction, _pitch, _fov = 70, _aspect = undefined, _near = 2, _far = 16000)
{
    var _s = __trenchbroom_state();
    if (_s.camera == -1) _s.camera = camera_create();
    _pitch = clamp(_pitch, -89.9, 89.9);
    if (_aspect == undefined)
    {
        var _target = surface_get_target();
        _aspect = surface_exists(_target) ? surface_get_width(_target) / max(1, surface_get_height(_target)) : window_get_width() / max(1, window_get_height());
    }
    var _c = dcos(_pitch);
    camera_set_view_mat(_s.camera, matrix_build_lookat(_x, _y, _z, _x + dcos(_direction) * _c, _y - dsin(_direction) * _c, _z + dsin(_pitch), 0, 0, 1));
    camera_set_proj_mat(_s.camera, matrix_build_projection_perspective_fov(-_fov, -_aspect, _near, _far));
    camera_apply(_s.camera);
    _s.view = [_direction, _pitch, dtan(_fov / 2), _aspect];
}

/// @func trenchbroom_camera_ray(x, y)
/// @desc The way from the camera of trenchbroom_camera through a point of its picture, for taps and clicks.
/// @param {Real} x 0 is the left side of the picture, 1 the right
/// @param {Real} y 0 is the top, 1 the bottom
/// @returns {Array<Real>} x, y, z with the length 1
function trenchbroom_camera_ray(_x, _y)
{
    var _v = __trenchbroom_state().view ?? [0, 0, 0.7, 1.7], _c = dcos(_v[0]), _s = dsin(_v[0]), _p = dcos(_v[1]), _q = dsin(_v[1]);
    var _r = (_x * 2 - 1) * _v[2] * _v[3], _u = (1 - _y * 2) * _v[2];
    // ahead + right * r + up * u
    var _dx = _c * _p + _s * _r - _c * _q * _u, _dy = -_s * _p + _c * _r + _s * _q * _u, _dz = _q + _p * _u, _l = point_distance_3d(0, 0, 0, _dx, _dy, _dz);
    return [_dx / _l, _dy / _l, _dz / _l];
}

/// @func trenchbroom_fog(level, color, start, end)
/// @desc Fog for trenchbroom_draw. Without this call the world's properties _fog_color, _fog_start and _fog_end count.
/// @param {Struct.TrenchBroomLevel} level
/// @param {Constant.Color} color
/// @param {Real} start distance where it begins
/// @param {Real} end distance where nothing else is seen. 0: no fog
function trenchbroom_fog(_level, _color, _start, _end)
{
    _level.__fog = [color_get_red(_color) / 255, color_get_green(_color) / 255, color_get_blue(_color) / 255, _start, _end > _start ? 1 / (_end - _start) : 0];
}

/// @ignore
function __trenchbroom_uniforms()
{
    var _s = __trenchbroom_state();
    if (_s.uniforms == undefined)
    {
        _s.uniforms = {
            rect: shader_get_uniform(shd_trenchbroom, "u_tb_rect"), look: shader_get_uniform(shd_trenchbroom, "u_tb_look"), fog_color: shader_get_uniform(shd_trenchbroom, "u_tb_fog_color"),
            fog: shader_get_uniform(shd_trenchbroom, "u_tb_fog"), light: shader_get_sampler_index(shd_trenchbroom, "u_tb_light"),
            eye: shader_get_uniform(shd_trenchbroom_depth, "u_tb_eye"), right: shader_get_uniform(shd_trenchbroom_depth, "u_tb_right"), up: shader_get_uniform(shd_trenchbroom_depth, "u_tb_up"),
            ahead: shader_get_uniform(shd_trenchbroom_depth, "u_tb_ahead"), lens: shader_get_uniform(shd_trenchbroom_depth, "u_tb_lens"),
            b_eye: shader_get_uniform(shd_trenchbroom_bake, "u_tb_eye"), b_right: shader_get_uniform(shd_trenchbroom_bake, "u_tb_right"), b_up: shader_get_uniform(shd_trenchbroom_bake, "u_tb_up"),
            b_ahead: shader_get_uniform(shd_trenchbroom_bake, "u_tb_ahead"), b_lens: shader_get_uniform(shd_trenchbroom_bake, "u_tb_lens"), b_color: shader_get_uniform(shd_trenchbroom_bake, "u_tb_color"),
            b_spot: shader_get_uniform(shd_trenchbroom_bake, "u_tb_spot"), b_cone: shader_get_uniform(shd_trenchbroom_bake, "u_tb_cone"), b_map: shader_get_sampler_index(shd_trenchbroom_bake, "u_tb_map"),
            b_size: shader_get_uniform(shd_trenchbroom_bake, "u_tb_size")
        };
    }
    return _s.uniforms;
}

/// @func trenchbroom_draw(level, [bright])
/// @desc Draws the whole level: the world and all entities with brushes, where they are now. Set a camera first (trenchbroom_camera), and
///       have a depth buffer (any surface has one; application_surface too). The first call works out the light.
/// @param {Struct.TrenchBroomLevel} level
/// @param {Real} [bright] brightness, default 1
function trenchbroom_draw(_level, _bright = 1)
{
    __trenchbroom_draw_list(_level, _level.entities, _bright);
}

/// @func trenchbroom_draw_entity(entity, [bright])
/// @desc Draws only the brushes of one entity.
/// @param {Struct.TrenchBroomEntity} entity
/// @param {Real} [bright]
function trenchbroom_draw_entity(_entity, _bright = 1)
{
    __trenchbroom_draw_list(_entity.level, [_entity], _bright);
}

/// @ignore
function __trenchbroom_draw_list(_level, _list, _bright)
{
    if (!_level.valid) return;
    if (_level.light_size > 0 && !_level.light_ready) trenchbroom_light(_level);
    var _u = __trenchbroom_uniforms(), _lit = _level.light_ready && _level.light_sprite != -1, _before = matrix_get(matrix_world), _fog = _level.__fog;
    if (_fog == undefined)
    {
        var _w = _level.entities[0], _end = trenchbroom_get_real(_w, "_fog_end", 0) * _level.scale;
        trenchbroom_fog(_level, trenchbroom_get_color(_w, "_fog_color", #8090A0), trenchbroom_get_real(_w, "_fog_start", 0) * _level.scale, _end);
        _fog = _level.__fog;
    }
    var _checker = __trenchbroom_checker();
    gpu_push_state();
    gpu_set_ztestenable(true);
    gpu_set_zwriteenable(true);
    gpu_set_alphatestenable(false);
    gpu_set_texfilter(true);
    gpu_set_tex_repeat(true);
    shader_set(shd_trenchbroom);
    shader_set_uniform_f(_u.fog_color, _fog[0], _fog[1], _fog[2]);
    shader_set_uniform_f(_u.fog, _fog[3], _fog[4]);
    texture_set_stage(_u.light, sprite_get_texture(_lit ? _level.light_sprite : _checker, 0));
    // first what is solid, then what one sees through
    for (var _pass = 0; _pass < 2; _pass++)
    {
        gpu_set_blendenable(_pass == 1);
        if (_pass == 1) { gpu_set_blendmode(bm_normal); gpu_set_zwriteenable(false); }
        for (var _i = 0; _i < array_length(_list); _i++)
        {
            var _e = _list[_i], _placed = false;
            if (!_e.shown) continue;
            for (var _k = 0; _k < array_length(_e.meshes); _k++)
            {
                var _m = _e.meshes[_k], _t = _level.textures[_m.texture], _through = (_t.flags & TrenchBroomMaterial.SeeThrough) != 0;
                if (_through != (_pass == 1)) continue;
                if (!_placed) { matrix_set(matrix_world, trenchbroom_entity_matrix(_e)); _placed = true; }
                if (_m.vertices == -1)
                {
                    _m.vertices = vertex_create_buffer_from_buffer_ext(_m.buffer, __trenchbroom_format().format, _m.offset, _m.count);
                    vertex_freeze(_m.vertices);
                }
                var _sprite = (_t.sprite != -1 && sprite_exists(_t.sprite) && sprite_get_width(_t.sprite) > 1) ? _t.sprite : _checker, _r = _t.__uvs;
                if (_r == undefined || _t.__ready != _sprite)
                {
                    _t.__ready = _sprite;
                    _r = sprite_get_uvs(_sprite, _t.image);
                    var _whole = _r[0] < 0.001 && _r[1] < 0.001 && _r[2] > 0.999 && _r[3] > 0.999;
                    _t.__uvs = [_r[0], _r[1], _r[2] - _r[0], _r[3] - _r[1], _whole ? 0 : 0.5 / max(1, sprite_get_width(_sprite))];
                    _r = _t.__uvs;
                }
                shader_set_uniform_f(_u.rect, _r[0], _r[1], _r[2], _r[3]);
                shader_set_uniform_f(_u.look, _bright, _t.alpha, (_t.flags & TrenchBroomMaterial.Holes) != 0 ? 0.5 : -1, _lit ? _r[4] : -1 - _r[4]);
                gpu_set_cullmode(_m.double_sided || _through || (_t.flags & TrenchBroomMaterial.Holes) != 0 ? cull_noculling : cull_counterclockwise);
                vertex_submit(_m.vertices, pr_trianglelist, sprite_get_texture(_sprite, _t.image));
            }
        }
    }
    texture_set_stage(_u.light, sprite_get_texture(_checker, 0));
    shader_reset();
    gpu_pop_state();
    matrix_set(matrix_world, _before);
}

/// @func trenchbroom_entity_matrix(entity)
/// @desc The matrix that puts the brushes of an entity where they are now, for your own drawing.
/// @param {Struct.TrenchBroomEntity} entity
/// @returns {Array<Real>}
function trenchbroom_entity_matrix(_e)
{
    var _c = dcos(_e.turn), _s = dsin(_e.turn);
    return [_c, -_s, 0, 0, _s, _c, 0, 0, 0, 0, 1, 0, _e.x + _e.move_x - _e.x * _c - _e.y * _s, _e.y + _e.move_y + _e.x * _s - _e.y * _c, _e.move_z, 1];
}

/// @ignore The lamps of the level: level.lights
function __trenchbroom_lights(_level)
{
    if (_level.lights != undefined) return _level.lights;
    var _out = [], _world = _level.entities[0], _s = _level.scale;
    for (var _i = 1; _i < array_length(_level.entities); _i++)
    {
        var _e = _level.entities[_i];
        if (string_pos("light", _e.classname) != 1) continue;
        var _c = trenchbroom_get_color(_e, "_color", trenchbroom_get_color(_e, "color", c_white)), _power = trenchbroom_get_real(_e, "light", 300);
        var _l = { kind: 0, x: _e.x, y: _e.y, z: _e.z, power: _power * _s, red: color_get_red(_c) / 255, green: color_get_green(_c) / 255, blue: color_get_blue(_c) / 255, dx: 0, dy: 0, dz: -1, outer: -2, inner: -1.5 };
        if (_e.classname == "light_sun" || _e.classname == "light_environment") _l.kind = 2;
        else if (string_pos("light_spot", _e.classname) == 1 || trenchbroom_get(_e, "mangle") != undefined || trenchbroom_get(_e, "target") != undefined) _l.kind = 1;
        if (_l.kind > 0)
        {
            var _to = trenchbroom_find(_level, trenchbroom_get(_e, "target", ""));
            if (array_length(_to) > 0) { _l.dx = _to[0].x - _e.x; _l.dy = _to[0].y - _e.y; _l.dz = _to[0].z - _e.z; }
            else if (trenchbroom_get(_e, "mangle") != undefined || trenchbroom_get(_e, "angles") != undefined || trenchbroom_get(_e, "angle") != undefined)
            {
                _l.dx = dcos(_e.angle) * dcos(_e.pitch);
                _l.dy = -dsin(_e.angle) * dcos(_e.pitch);
                _l.dz = dsin(_e.pitch);
            }
        }
        if (_l.kind == 1)
        {
            // "angle" is the direction when the editor turns the lamp; the whole cone is "_cone"
            var _cone = clamp(trenchbroom_get_real(_e, "_cone", 60), 1, 178) / 2, _soft = clamp(trenchbroom_get_real(_e, "_softcone", _cone * 1.4), 0, _cone * 2) / 2;
            _l.outer = dcos(_cone);
            _l.inner = max(_l.outer + 0.0005, dcos(_soft));
        }
        if (_l.kind == 2) _l.power = _power / 255;
        if (_power > 0) array_push(_out, _l);
    }
    var _sun = trenchbroom_get_real(_world, "_sunlight", 0);
    if (_sun > 0)
    {
        var _c = trenchbroom_get_color(_world, "_sunlight_color", c_white), _m = trenchbroom_get_numbers(_world, "_sun_mangle", [0, -90, 0]), _yaw = _m[0], _pitch = array_length(_m) > 1 ? _m[1] : -90;
        array_push(_out, { kind: 2, x: 0, y: 0, z: 0, power: _sun / 255, red: color_get_red(_c) / 255, green: color_get_green(_c) / 255, blue: color_get_blue(_c) / 255,
            dx: dcos(_yaw) * dcos(_pitch), dy: -dsin(_yaw) * dcos(_pitch), dz: dsin(_pitch), outer: -2, inner: -1.5 });
    }
    var _sky = trenchbroom_get_real(_world, "_sunlight2", 0);
    if (_sky > 0)
    {
        // light from the whole sky: many weak suns, evenly spread over it
        var _c = trenchbroom_get_color(_world, "_sunlight2_color", c_white), _many = 24;
        for (var _i = 0; _i < _many; _i++)
        {
            var _h = 0.12 + 0.88 * (_i + 0.5) / _many, _r = sqrt(1 - _h * _h), _a = _i * 137.50776;
            array_push(_out, { kind: 3, x: 0, y: 0, z: 0, power: _sky / 255 / _many * 1.4, red: color_get_red(_c) / 255, green: color_get_green(_c) / 255, blue: color_get_blue(_c) / 255,
                dx: dcos(_a) * _r, dy: dsin(_a) * _r, dz: -_h, outer: -2, inner: -1.5 });
        }
    }
    for (var _i = 0; _i < array_length(_out); _i++)
    {
        var _l = _out[_i], _n = max(0.000001, point_distance_3d(0, 0, 0, _l.dx, _l.dy, _l.dz));
        _l.dx /= _n;
        _l.dy /= _n;
        _l.dz /= _n;
    }
    _level.lights = _out;
    return _out;
}

/// @ignore The light that is everywhere: [red, green, blue]
function __trenchbroom_minlight(_level)
{
    var _w = _level.entities[0], _none = array_length(__trenchbroom_lights(_level)) == 0;
    var _v = trenchbroom_get_real(_w, "_minlight", _none ? 200 : 16) / 255, _c = trenchbroom_get_color(_w, "_minlight_color", c_white);
    return [_v * color_get_red(_c) / 255, _v * color_get_green(_c) / 255, _v * color_get_blue(_c) / 255];
}

/// @ignore Do surfaces begin at the top (-1) or the bottom (1) for a shader that writes its own places? Draws something in the upper half
/// and looks where it went
function __trenchbroom_flip()
{
    var _s = __trenchbroom_state();
    if (_s.flip != undefined) return _s.flip;
    var _u = __trenchbroom_uniforms(), _f = surface_create(16, 16), _v = vertex_create_buffer(), _p = [10, -100, 1, 10, 100, 1, 10, 100, 100, 10, -100, 1, 10, 100, 100, 10, -100, 100];
    __trenchbroom_format();
    vertex_begin(_v, _s.cast_format);
    for (var _i = 0; _i < 18; _i += 3) vertex_position_3d(_v, _p[_i], _p[_i + 1], _p[_i + 2]);
    vertex_end(_v);
    surface_set_target(_f);
    draw_clear_alpha(c_white, 1);
    gpu_push_state();
    gpu_set_blendenable(false);
    gpu_set_cullmode(cull_noculling);
    gpu_set_ztestenable(false);
    shader_set(shd_trenchbroom_depth);
    shader_set_uniform_f(_u.eye, 0, 0, 0);
    shader_set_uniform_f(_u.right, 0, 1, 0);
    shader_set_uniform_f(_u.up, 0, 0, 1);
    shader_set_uniform_f(_u.ahead, 1, 0, 0);
    shader_set_uniform_f(_u.lens, 1, 1, 0, 1000);
    vertex_submit(_v, pr_trianglelist, -1);
    shader_reset();
    gpu_pop_state();
    surface_reset_target();
    var _top = color_get_red(surface_getpixel(_f, 8, 2)), _low = color_get_red(surface_getpixel(_f, 8, 13));
    surface_free(_f);
    vertex_delete_buffer(_v);
    _s.flip = _top < _low ? -1 : 1;
    return _s.flip;
}

/// @func trenchbroom_light(level)
/// @desc Works out the light of all lamps with their shadows and keeps it in a picture. trenchbroom_draw does it by itself the first
///       time; call it in a Draw event when you want it earlier, or again after you changed level.lights.
/// @param {Struct.TrenchBroomLevel} level
/// @returns {Bool}
function trenchbroom_light(_level)
{
    if (!_level.valid || _level.light_size <= 0) { __trenchbroom_fail("the level has no places for light"); return false; }
    var _t0 = get_timer(), _size = _level.light_size;
    _level.__light_free();
    if (_level.__light_data != -1)
    {
        // it came with the compact file
        var _f = surface_create(_size, _size);
        buffer_set_surface(_level.__light_data, _f, 0);
        _level.light_sprite = sprite_create_from_surface(_f, 0, 0, _size, _size, false, false, 0, 0);
        surface_free(_f);
        _level.light_ready = true;
        return true;
    }
    if (_level.__bake_buffer == -1) { _level.light_ready = true; return false; }
    var _lights = __trenchbroom_lights(_level), _base = __trenchbroom_minlight(_level), _u = __trenchbroom_uniforms(), _flip = __trenchbroom_flip(), _st = __trenchbroom_format();
    var _blank = sprite_get_texture(__trenchbroom_checker(), 0), _s = _level.scale;
    var _bake = vertex_create_buffer_from_buffer(_level.__bake_buffer, _st.light_format);
    vertex_freeze(_bake);
    var _cast = _level.__casters_buffer == -1 ? -1 : vertex_create_buffer_from_buffer(_level.__casters_buffer, _st.cast_format);
    if (_cast != -1) vertex_freeze(_cast);
    var _before = [matrix_get(matrix_view), matrix_get(matrix_projection), matrix_get(matrix_world)];
    var _atlas = surface_create(_size, _size), _map_size = clamp(_level.options[$ "shadow_size"] ?? 512, 64, 4096), _map = surface_create(_map_size, _map_size), _big = -1;
    gpu_push_state();
    matrix_set(matrix_world, matrix_build_identity());
    gpu_set_cullmode(cull_noculling);
    gpu_set_alphatestenable(false);
    gpu_set_texfilter(false);
    gpu_set_tex_repeat(false);
    surface_set_target(_atlas);
    draw_clear_alpha(make_color_rgb(min(255, round(_base[0] * 127.5)), min(255, round(_base[1] * 127.5)), min(255, round(_base[2] * 127.5))), 1);
    surface_reset_target();
    // the ball around the level, for suns
    var _mx = (_level.x1 + _level.x2) / 2, _my = (_level.y1 + _level.y2) / 2, _mz = (_level.z1 + _level.z2) / 2, _ball = point_distance_3d(_level.x1, _level.y1, _level.z1, _level.x2, _level.y2, _level.z2) / 2 + 8 * _s;
    static _sides = [[1, 0, 0, 0, 1, 0, 0, 0, 1], [-1, 0, 0, 0, -1, 0, 0, 0, 1], [0, 1, 0, -1, 0, 0, 0, 0, 1], [0, -1, 0, 1, 0, 0, 0, 0, 1], [0, 0, 1, 0, 1, 0, -1, 0, 0], [0, 0, -1, 0, 1, 0, 1, 0, 0]];
    for (var _i = 0; _i < array_length(_lights); _i++)
    {
        var _l = _lights[_i], _sun = _l.kind >= 2, _many = _sun ? 1 : 6;
        for (var _k = 0; _k < _many; _k++)
        {
            var _d, _ex = _l.x, _ey = _l.y, _ez = _l.z, _range = max(_l.power, 1 * _s), _lens = 0.98, _shadow = _map, _wide = _map_size;
            if (_sun)
            {
                var _ax = -_l.dy, _ay = _l.dx, _az = 0;
                if (abs(_l.dz) > 0.9) { _ax = _l.dz; _ay = 0; _az = -_l.dx; }
                var _n = sqrt(_ax * _ax + _ay * _ay + _az * _az);
                _ax /= _n;
                _ay /= _n;
                _az /= _n;
                _d = [_l.dx, _l.dy, _l.dz, _ax, _ay, _az, _l.dy * _az - _l.dz * _ay, _l.dz * _ax - _l.dx * _az, _l.dx * _ay - _l.dy * _ax];
                _ex = _mx - _l.dx * _ball;
                _ey = _my - _l.dy * _ball;
                _ez = _mz - _l.dz * _ball;
                _range = _ball * 2;
                _lens = 1 / _ball;
                if (_l.kind == 2)
                {
                    // the sun gets a finer picture of its own
                    if (_big == -1) _big = surface_create(min(2048, _map_size * 4), min(2048, _map_size * 4));
                    _shadow = _big;
                    _wide = surface_get_width(_big);
                }
            }
            else
            {
                _d = _sides[_k];
                // a side the cone doesn't reach
                if (_l.kind == 1 && _l.dx * _d[0] + _l.dy * _d[1] + _l.dz * _d[2] < dcos(min(180, 54.8 + darccos(_l.outer)))) continue;
            }
            surface_set_target(_shadow);
            draw_clear_alpha(c_white, 1);
            if (_cast != -1)
            {
                gpu_set_blendenable(false);
                gpu_set_ztestenable(true);
                gpu_set_zwriteenable(true);
                shader_set(shd_trenchbroom_depth);
                shader_set_uniform_f(_u.eye, _ex, _ey, _ez);
                shader_set_uniform_f(_u.right, _d[3], _d[4], _d[5]);
                shader_set_uniform_f(_u.up, _d[6], _d[7], _d[8]);
                shader_set_uniform_f(_u.ahead, _d[0], _d[1], _d[2]);
                shader_set_uniform_f(_u.lens, _lens, 0.5 * _s, _sun ? 1 : 0, _range);
                vertex_submit(_cast, pr_trianglelist, -1);
                shader_reset();
            }
            surface_reset_target();
            surface_set_target(_atlas);
            gpu_set_ztestenable(false);
            gpu_set_zwriteenable(false);
            gpu_set_blendenable(true);
            gpu_set_blendmode_ext(bm_one, bm_one);
            shader_set(shd_trenchbroom_bake);
            shader_set_uniform_f(_u.b_eye, _ex, _ey, _ez);
            shader_set_uniform_f(_u.b_right, _d[3], _d[4], _d[5]);
            shader_set_uniform_f(_u.b_up, _d[6], _d[7], _d[8]);
            shader_set_uniform_f(_u.b_ahead, _d[0], _d[1], _d[2]);
            shader_set_uniform_f(_u.b_lens, _lens, _flip, _sun ? 1 : 0, _range);
            shader_set_uniform_f(_u.b_size, 1 / _wide, _s, _sun ? 2 * _ball / _wide : 2 / _wide);
            shader_set_uniform_f(_u.b_color, _l.red, _l.green, _l.blue, _sun ? _l.power : 1 / (255 * _s));
            shader_set_uniform_f(_u.b_spot, _l.dx, _l.dy, _l.dz);
            shader_set_uniform_f(_u.b_cone, _l.outer, 1 / (_l.inner - _l.outer));
            texture_set_stage(_u.b_map, surface_get_texture(_shadow));
            vertex_submit(_bake, pr_trianglelist, -1);
            // a browser draws nothing into a surface that is still in use as a picture
            texture_set_stage(_u.b_map, _blank);
            shader_reset();
            surface_reset_target();
        }
    }
    gpu_pop_state();
    matrix_set(matrix_view, _before[0]);
    matrix_set(matrix_projection, _before[1]);
    matrix_set(matrix_world, _before[2]);
    _level.light_sprite = sprite_create_from_surface(_atlas, 0, 0, _size, _size, false, false, 0, 0);
    surface_free(_atlas);
    surface_free(_map);
    if (_big != -1) surface_free(_big);
    vertex_delete_buffer(_bake);
    if (_cast != -1) vertex_delete_buffer(_cast);
    _level.light_ready = true;
    _level.timing.light += (get_timer() - _t0) / 1000;
    return true;
}

/// @func trenchbroom_light_at(level, x, y, z)
/// @desc How bright it is at a place, for things that aren't part of the level: sprites, characters. Looks at every lamp, with the walls
///       between: once in a step for a few things is fine, not for hundreds.
/// @param {Struct.TrenchBroomLevel} level
/// @param {Real} x
/// @param {Real} y
/// @param {Real} z
/// @returns {Array<Real>} red, green, blue. 1 is the picture as it is, more is brighter
function trenchbroom_light_at(_level, _x, _y, _z)
{
    var _out = __trenchbroom_minlight(_level), _lights = __trenchbroom_lights(_level), _far = point_distance_3d(_level.x1, _level.y1, _level.z1, _level.x2, _level.y2, _level.z2) + _level.scale;
    for (var _i = 0; _i < array_length(_lights); _i++)
    {
        var _l = _lights[_i], _b = _l.power, _tx = _l.x, _ty = _l.y, _tz = _l.z;
        if (_l.kind >= 2) { _tx = _x - _l.dx * _far; _ty = _y - _l.dy * _far; _tz = _z - _l.dz * _far; }
        else
        {
            var _n = point_distance_3d(_x, _y, _z, _tx, _ty, _tz);
            _b = (_l.power - _n) / (255 * _level.scale);
            if (_b <= 0) continue;
            if (_l.kind == 1 && _n > 0) _b *= clamp((((_x - _tx) * _l.dx + (_y - _ty) * _l.dy + (_z - _tz) * _l.dz) / _n - _l.outer) / (_l.inner - _l.outer), 0, 1);
            if (_b <= 0) continue;
        }
        if (__trenchbroom_blocked(_level, _x, _y, _z, _tx, _ty, _tz)) continue;
        // half of it for the side that looks away, as on a round thing
        _b *= 0.75;
        _out[0] += _b * _l.red;
        _out[1] += _b * _l.green;
        _out[2] += _b * _l.blue;
    }
    return _out;
}

// What the demo adds to a level: flames, coloured glass, beams of light and a glow. The places come from the level: point entities with the
// properties flame, glass and beam, so they can be moved in the editor. Not part of GMTrenchBroom: copy it if you like it.

function DemoGlow(_level) constructor
{
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_colour();
    vertex_format_add_texcoord(); // place in the quad
    vertex_format_add_texcoord(); // size, kind
    vertex_format_add_texcoord(); // width and height of a window, or a number of its own
    format = vertex_format_end();
    glass = vertex_create_buffer();
    light = vertex_create_buffer();
    vertex_begin(glass, format);
    vertex_begin(light, format);
    surfaces = array_create(3, -1);
    flames = 0;
    windows = 0;

    static quad = function(_b, _p, _color, _size, _kind, _w, _h)
    {
        static _order = [0, 1, 2, 0, 2, 3], _at = [[0, 0], [1, 0], [1, 1], [0, 1]];
        for (var _i = 0; _i < 6; _i++)
        {
            var _k = _order[_i], _q = array_length(_p) == 1 ? _p[0] : _p[_k];
            vertex_position_3d(_b, _q[0], _q[1], _q[2]);
            vertex_colour(_b, _color, 1);
            vertex_texcoord(_b, _at[_k][0], _at[_k][1]);
            vertex_texcoord(_b, _size, _kind);
            vertex_texcoord(_b, _w, _h);
        }
    };

    var _all = trenchbroom_entities(_level);
    for (var _i = 0; _i < array_length(_all); _i++)
    {
        var _e = _all[_i], _size = trenchbroom_get_real(_e, "flame"), _glass = trenchbroom_get_numbers(_e, "glass"), _o = trenchbroom_get_numbers(_e, "origin");
        if (_o == undefined) continue;
        var _x = _o[0], _y = -_o[1], _z = _o[2]; // the editor's y goes up, GameMaker's down
        if (_size > 0)
        {
            flames++;
            quad(light, [[_x, _y, _z]], c_white, _size * 4.5, 1, _i, 0);
            quad(light, [[_x, _y, _z]], c_white, _size, 0, _i, 0);
        }
        if (_glass == undefined) continue;
        windows++;
        var _color = trenchbroom_get_color(_e, "_color", c_white), _look = trenchbroom_get_real(_e, "look", 1), _w = _glass[0] / 2, _h = _glass[1] / 2, _along = _look > 1 ? [0, 1] : [1, 0];
        var _side = [_along[0] * _w, _along[1] * _w];
        quad(glass, [[_x - _side[0], _y - _side[1], _z + _h], [_x + _side[0], _y + _side[1], _z + _h], [_x + _side[0], _y + _side[1], _z - _h], [_x - _side[0], _y - _side[1], _z - _h]], _color, trenchbroom_get_real(_e, "seed"), 2 + _look, _w * 2, _h * 2);
        var _beam = trenchbroom_get_numbers(_e, "beam");
        if (_beam == undefined) continue;
        // a beam is a few soft sheets, upright and lying ones
        var _far = trenchbroom_get_real(_e, "beam_far", 300), _to = [_beam[0] * _far, -_beam[1] * _far, _beam[2] * _far], _n = _look == 3 ? 9 : 5;
        for (var _k = 0; _k < _n; _k++)
        {
            var _f = (_k + 0.5) / _n * 2 - 1, _r = _look == 3 ? sqrt(1 - _f * _f) : 0.94, _a = [_x + _side[0] * _f, _y + _side[1] * _f], _up = _h * _r * 0.96;
            quad(light, [[_a[0], _a[1], _z + _up], [_a[0] + _to[0], _a[1] + _to[1], _z + _up + _to[2]], [_a[0] + _to[0], _a[1] + _to[1], _z - _up + _to[2]], [_a[0], _a[1], _z - _up]], _color, 1 / _n, 2, _i + _k * 0.37, _far);
            var _zz = _z + _h * _f * 0.96, _s = [_side[0] * _r, _side[1] * _r];
            quad(light, [[_x - _s[0], _y - _s[1], _zz], [_x - _s[0] + _to[0], _y - _s[1] + _to[1], _zz + _to[2]], [_x + _s[0] + _to[0], _y + _s[1] + _to[1], _zz + _to[2]], [_x + _s[0], _y + _s[1], _zz]], _color, 1 / _n, 2, _i + _k * 0.37, _far);
        }
    }
    vertex_end(glass);
    vertex_end(light);
    static on = function() { return flames + windows > 0; };

    /// In the Draw event, after trenchbroom_draw: strength from 0 to 1
    static draw = function(_yaw, _pitch, _time, _sun = 1)
    {
        if (!on()) return;
        shader_set(shd_demo_glow);
        shader_set_uniform_f(shader_get_uniform(shd_demo_glow, "u_right"), dsin(_yaw), dcos(_yaw), 0);
        shader_set_uniform_f(shader_get_uniform(shd_demo_glow, "u_up"), -dcos(_yaw) * dsin(_pitch), dsin(_yaw) * dsin(_pitch), dcos(_pitch));
        shader_set_uniform_f(shader_get_uniform(shd_demo_glow, "u_clock"), _time, _sun);
        gpu_set_cullmode(cull_noculling);
        gpu_set_ztestenable(true);
        gpu_set_zwriteenable(true);
        if (windows > 0) vertex_submit(glass, pr_trianglelist, -1);
        gpu_set_zwriteenable(false);
        gpu_set_blendmode_ext(bm_one, bm_one);
        vertex_submit(light, pr_trianglelist, -1);
        gpu_set_blendmode(bm_normal);
        gpu_set_ztestenable(false);
        shader_reset();
    };

    static canvas = function(_i, _w, _h)
    {
        if (surface_exists(surfaces[_i]) && (surface_get_width(surfaces[_i]) != _w || surface_get_height(surfaces[_i]) != _h)) surface_free(surfaces[_i]);
        if (!surface_exists(surfaces[_i])) surfaces[_i] = surface_create(_w, _h);
        return surfaces[_i];
    };

    /// In the Draw GUI event: the picture with its glow. Gives the surface, for a film
    static finish = function(_w, _h, _keep = false)
    {
        if (!on()) return -1;
        var _from = application_surface, _fw = surface_get_width(_from), _fh = surface_get_height(_from), _qw = max(1, _fw div 4), _qh = max(1, _fh div 4);
        gpu_set_texfilter(true);
        gpu_set_blendenable(false);
        for (var _i = 0; _i < 2; _i++)
        {
            surface_set_target(canvas(_i, _qw, _qh));
            shader_set(shd_demo_blur);
            shader_set_uniform_f(shader_get_uniform(shd_demo_blur, "u_step"), _i ? 0 : 1 / _qw, _i ? 1 / _qh : 0, _i ? 0 : 1);
            draw_surface_stretched(_i ? surfaces[0] : _from, 0, 0, _qw, _qh);
            shader_reset();
            surface_reset_target();
        }
        gpu_set_blendenable(true);
        gpu_set_blendmode(bm_add);
        if (_keep)
        {
            surface_set_target(canvas(2, _fw, _fh));
            gpu_set_blendenable(false);
            draw_surface(_from, 0, 0);
            gpu_set_blendenable(true);
            draw_surface_stretched_ext(surfaces[1], 0, 0, _fw, _fh, c_white, 0.6);
            surface_reset_target();
        }
        else draw_surface_stretched_ext(surfaces[1], 0, 0, _w, _h, c_white, 0.6);
        gpu_set_blendmode(bm_normal);
        gpu_set_texfilter(false);
        return surfaces[2];
    };

    static clean = function()
    {
        vertex_delete_buffer(glass);
        vertex_delete_buffer(light);
        vertex_format_delete(format);
        for (var _i = 0; _i < 3; _i++) if (surface_exists(surfaces[_i])) surface_free(surfaces[_i]);
    };
}

/// The film's way through the cathedral: x, y, z, direction, degrees up at a time, smooth between the points
function demo_film_place(_time)
{
    static _way = [[0, 30, 0, 44, 0, 6], [3, 300, 14, 62, 3, 12], [6, 660, -50, 110, 16, 14], [8.5, 960, -30, 190, 4, 4], [11, 1200, 40, 300, -2, 4], [13.4, 1500, 40, 420, 70, -4], [16, 1610, 60, 470, 172, -14], [18, 1560, 60, 450, 174, -12]];
    var _n = array_length(_way), _i = 0;
    while (_i < _n - 2 && _time >= _way[_i + 1][0]) _i++;
    var _a = _way[max(0, _i - 1)], _b = _way[_i], _c = _way[_i + 1], _d = _way[min(_n - 1, _i + 2)], _t = clamp((_time - _b[0]) / (_c[0] - _b[0]), 0, 1), _out = [];
    for (var _k = 1; _k < 6; _k++)
    {
        var _m1 = _i == 0 ? 0 : (_c[_k] - _a[_k]) / (_c[0] - _a[0]) * (_c[0] - _b[0]), _m2 = _i == _n - 2 ? 0 : (_d[_k] - _b[_k]) / (_d[0] - _b[0]) * (_c[0] - _b[0]);
        var _t2 = _t * _t, _t3 = _t2 * _t;
        array_push(_out, _b[_k] * (2 * _t3 - 3 * _t2 + 1) + _m1 * (_t3 - 2 * _t2 + _t) + _c[_k] * (3 * _t2 - 2 * _t3) + _m2 * (_t3 - _t2));
    }
    return _out;
}

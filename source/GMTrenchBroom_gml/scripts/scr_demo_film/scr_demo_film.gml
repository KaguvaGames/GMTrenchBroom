// Films of the demo, picture by picture: GMTRENCHBROOM_FILM=castle, cathedral, walk, gate, lift, golems, forge or live. Each picture is 1/60 of
// a second. GMTRENCHBROOM_FROM, _LONG: seconds. _STILLS=0.5,3: only these moments. They go to the folder gmtrenchbroom_show_<name>.

function demo_film_init()
{
    film_what = demo_switch("film");
    film_time = 0;
    film_from = 0;
    film_long = 10;
    film_stills = [];
    film_saved = 0;
    film_small = -1;
    film_events = {};
    if (film_what == "") exit;
    film = "stage";
    which = (film_what == "golems" || film_what == "forge") ? 3 : ((film_what == "cathedral" || film_what == "walk") ? 0 : 2);
    file = levels[which];
    if (demo_switch("from") != "") film_from = real(demo_switch("from"));
    if (demo_switch("long") != "") film_long = real(demo_switch("long"));
    if (demo_switch("stills") != "") { film_stills = array_map(string_split(demo_switch("stills"), ","), function(_t) { return real(_t); }); film_long = film_stills[array_length(film_stills) - 1] + 0.1; film_from = 0; }
    directory_create("gmtrenchbroom_show_" + film_what);
}

/// A smooth way through points [seconds, x, y, z, and where it looks: x, y, z]
function demo_film_way(_way, _time)
{
    var _n = array_length(_way), _i = 0, _out = [];
    while (_i < _n - 2 && _time >= _way[_i + 1][0]) _i++;
    var _a = _way[max(0, _i - 1)], _b = _way[_i], _c = _way[_i + 1], _d = _way[min(_n - 1, _i + 2)], _t = clamp((_time - _b[0]) / (_c[0] - _b[0]), 0, 1);
    for (var _k = 1; _k < 7; _k++)
    {
        var _m1 = (_c[_k] - _a[_k]) / (_c[0] - _a[0]) * (_c[0] - _b[0]), _m2 = (_d[_k] - _b[_k]) / (_d[0] - _b[0]) * (_c[0] - _b[0]), _t2 = _t * _t, _t3 = _t2 * _t;
        array_push(_out, _b[_k] * (2 * _t3 - 3 * _t2 + 1) + _m1 * (_t3 - 2 * _t2 + _t) + _c[_k] * (3 * _t2 - 2 * _t3) + _m2 * (_t3 - _t2));
    }
    return demo_look(_out[0], _out[1], _out[2], _out[3], _out[4], _out[5]);
}
function demo_look(_x, _y, _z, _tx, _ty, _tz) { return [_x, _y, _z, point_direction(_x, _y, _tx, _ty), darctan2(_tz - _z, point_distance(_x, _y, _tx, _ty))]; }

/// Once, when film_time passes a moment
function demo_film_at(_seconds)
{
    var _key = "t" + string(_seconds);
    if (film_time < _seconds || variable_struct_exists(film_events, _key)) return false;
    film_events[$ _key] = true;
    return true;
}

/// What happens in this 1/60 second; gives the camera: x, y, z, direction, degrees up
function demo_film_step()
{
    var _t = film_time, _c, _a;
    switch (film_what)
    {
        case "castle":
            if (demo_film_at(0)) { start_build(6.4); build.clock = 0.9; }
            lamps = clamp((_t - 6.3) / 1.6, 0, 1);
            return demo_film_way([[0, -420, 420, 40, 300, -40, 70], [3, -560, 540, 170, 330, -30, 120], [6, -740, 520, 300, 400, 0, 150], [8, -800, 400, 320, 430, 0, 160], [11, -820, 190, 280, 440, 0, 180]], _t);
        case "cathedral":
            if (demo_film_at(0)) { start_build(6.0); build.clock = 0.7; }
            lamps = clamp((_t - 6.0) / 1.8, 0, 1);
            return demo_film_way([[0, 40, 60, 120, 700, -10, 170], [4, 130, 20, 110, 800, 0, 230], [7, 260, -20, 100, 1000, 0, 290], [11, 420, -20, 110, 1200, 0, 300]], _t);
        case "walk": return demo_film_place(film_time + 0.4);
        case "gate":
            // over the bridge, the gate goes up, through the yard to the keep: a walker, with everything he bumps into
            if (demo_film_at(0)) { walker.x = -560; walker.y = 6; walker.z = 2; eye = 2; yaw = 0; }
            if (demo_film_at(0.5)) with (obj_tb_door) open();
            _a = _t < 1.0 ? 90 : 168;
            walker.move(_a, clamp(-walker.y, -20, 20) + (walker.x > 240 && walker.x < 560 ? (walker.x < 400 ? 116 : -116) : 0), dt);
            with (obj_tb_coin) if (point_distance_3d(x, y, z, other.walker.x, other.walker.y, other.walker.z + 40) < 60) instance_destroy();
            eye += (walker.z - eye) * (1 - exp(-10 * dt));
            bob += _a * dt;
            _c = walker.x > 200 && walker.x < 560 ? 10 : 0;
            return [walker.x, walker.y + 2 * dsin(bob * 1.9), eye + 50 + 1.6 * dsin(bob * 3.8), dsin(_t * 40) * 3 - _c * dsin((walker.x - 200)), 5 + 5 * dsin(_t * 30)];
        case "lift":
            if (demo_film_at(0)) { walker.x = 880; walker.y = 0; walker.z = 14; eye = 14; with (obj_tb_lift) { at = 26; goes = 1; } }
            walker.move(0, 0, dt);
            with (obj_tb_lift) other.eye = at + 12;
            // up, and then to the edge of the roof, where the sun goes down
            _a = clamp((_t - 4.3) / 3.6, 0, 1);
            _a = _a * _a * (3 - 2 * _a);
            _c = clamp((_t - 3.2) / 1.8, 0, 1);
            _c = _c * _c * (3 - 2 * _c);
            return demo_look(880 - 150 * _a, 24 - 30 * _a, eye + 52 + 20 * _a, 880 - lerp(170 * dcos(_t * 17 - 30), 700, _c), lerp(-170 * dsin(_t * 17 - 30), -40 + 12 * (_t - 5), _c), eye + lerp(84 + 20 * dsin(_t * 50), lerp(20, -110, _a), _c));
        case "golems":
            // backwards along the way, and they come after him
            instance_destroy(obj_tb_coin);
            if (demo_film_at(0)) { walker.x = 1840; walker.y = 0; walker.z = 0; with (obj_tb_golem) { if (home < 1200) { wake = 1000; awake = 0.001; } else if (size > 1.5) { wake = 0; awake = 0.6; x = 2060; } else { wake = home > 1600 ? 0.3 : 4.2; awake = home > 1600 ? 0.3 : 0.001; } } }
            walker.x = 1830 - 84 * _t;
            with (obj_tb_golem) if (awake >= wake) other.walker.x = min(other.walker.x, x - 150 * size);
            walker.x = max(walker.x, 1070);
            walker.y = 14 * dsin(_t * 50);
            return demo_look(walker.x - 60, 20 * dsin(_t * 33), 46 + 12 * dsin(_t * 24), walker.x + 180, 0, 66 + 8 * dsin(_t * 24));
        case "forge":
            walker.x = 3000;
            return demo_film_way([[0, 150, 64, 78, 420, -20, 10], [2.5, 330, 40, 84, 560, -10, 0], [5, 520, -56, 74, 760, 10, 16], [7.5, 800, -50, 84, 1040, 10, 0], [10, 1010, 40, 88, 1260, 0, 20], [12, 1120, 60, 92, 1420, 0, 40]], _t);
        case "live":
            demo_film_live();
            return demo_film_way([[0, -760, 560, 250, 420, 20, 110], [5, -880, 420, 290, 420, 0, 130], [10, -940, 260, 300, 430, 0, 140]], _t);
    }
    return [0, 0, 100, 0, 0];
}

/// The level as somebody saves it again and again: the film writes the file, and trenchbroom_watch loads it into the running game
function demo_film_live()
{
    static _saves = [0.0, 0.8, 1.6, 2.3, 3.0, 3.7, 4.5, 5.3, 6.2, 7.2, 7.9, 8.6];
    if (live == undefined)
    {
        var _b = buffer_load(levels[2]);
        live = { text: buffer_read(_b, buffer_text), next: 0 };
        buffer_delete(_b);
        live.steps = trenchbroom_get_numbers(level.entities[0], "_steps");
    }
    if (live.next >= array_length(_saves) || film_time < _saves[live.next]) exit;
    var _n = live.next++, _steps = live.steps, _text = live.text, _last = array_length(_steps) - 1;
    if (_n < _last)
    {
        // without the blocks that come later, and without what moves
        _text = string_copy(_text, 1, string_pos($"// brush {_steps[_n]}\n", _text) - 1) + "}\n";
    }
    var _sun = _n <= _last ? "62 -58 0" : ["56 -46 0", "48 -34 0", "38 -24 0"][clamp(_n - _last - 1, 0, 2)], _color = _n <= _last ? "255 244 224" : ["255 226 186", "255 200 140", "255 176 104"][clamp(_n - _last - 1, 0, 2)];
    _text = string_replace(_text, "\"_sun_mangle\" \"38 -24 0\"", $"\"_sun_mangle\" \"{_sun}\"");
    _text = string_replace(_text, "\"_sunlight_color\" \"255 176 104\"", $"\"_sunlight_color\" \"{_color}\"");
    var _f = file_text_open_write("live.map");
    file_text_write_string(_f, _text);
    file_text_close(_f);
    if (_n == 0) { trenchbroom_watch(level, undefined, "live.map"); level.__watch.sum = ""; }
    // the film waits until the game has seen it, as a player would see it some tenths of a second later
    var _t = current_time + 4000, _was = level.__watch.sum;
    while (level.__watch.sum == _was && current_time < _t) trenchbroom_update();
    glow.clean();
    glow = new DemoGlow(level);
    around.clean();
    around = new DemoSky(level);
}

/// Draw GUI: saves the picture, and the next step. true: it is over
function demo_film_save(_surface)
{
    var _want = false;
    if (array_length(film_stills) > 0) { for (var _i = 0; _i < array_length(film_stills); _i++) if (abs(film_stills[_i] - film_time) < 0.5 / 60) _want = true; }
    else _want = film_time >= film_from - 0.0001;
    if (_want)
    {
        if (!surface_exists(film_small)) film_small = surface_create(1920, 1080);
        surface_set_target(film_small);
        gpu_set_blendenable(false);
        gpu_set_texfilter(true);
        draw_surface_stretched(_surface, 0, 0, 1920, 1080);
        gpu_set_texfilter(false);
        gpu_set_blendenable(true);
        surface_reset_target();
        surface_save(film_small, $"gmtrenchbroom_show_{film_what}/" + string_replace_all(string_format(film_saved++, 4, 0), " ", "0") + ".png");
    }
    film_time += 1 / 60;
    if (film_time > film_from + film_long - 0.0001) { show_debug_message($"GMTRENCHBROOM film {film_saved} pictures"); show_debug_message("###game_end"); game_end(); }
}

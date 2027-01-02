// The demo's own helpers: buttons a finger can press, texts, the switches of the self-test. Not part of GMTrenchBroom.

/// A switch from an environment variable, the command line (-autotest), the page's address (?autotest=1) or the file demo_switches.txt
function demo_switch(_name)
{
    static _file = undefined;
    if (_file == undefined)
    {
        _file = {};
        if (file_exists("demo_switches.txt"))
        {
            var _f = file_text_open_read("demo_switches.txt"), _w = string_split(file_text_read_string(_f), ";", true);
            file_text_close(_f);
            for (var _i = 0; _i < array_length(_w); _i++) { var _p = string_split(_w[_i], "="); if (array_length(_p) == 2) variable_struct_set(_file, _p[0], _p[1]); }
        }
    }
    if (variable_struct_exists(_file, _name)) return variable_struct_get(_file, _name);
    var _v = environment_get_variable("GMTRENCHBROOM_" + string_upper(_name));
    if (is_string(_v) && _v != "") return _v;
    for (var _i = 0; _i <= parameter_count(); _i++)
    {
        var _p = parameter_string(_i);
        if (_p == "-" + _name) return "1";
        if (string_pos(_name + "=", _p) == 1) return string_delete(_p, 1, string_length(_name) + 1);
    }
    return "";
}

/// Seconds for this step. In a film each picture is 1/60 of a second, however long it takes to draw
function demo_dt() { return instance_exists(obj_demo) && obj_demo.film != "" ? 1 / 60 : min(delta_time / 1000000, 0.1); }

function demo_is_phone() { return os_type == os_android || os_type == os_ios; }

function demo_text(_x, _y, _text, _size = 1.3, _color = c_white, _align = fa_left)
{
    draw_set_halign(_align);
    draw_set_valign(fa_top);
    draw_text_transformed_color(_x + 2, _y + 2, _text, _size, _size, 0, c_black, c_black, c_black, c_black, 0.7);
    draw_text_transformed_color(_x, _y, _text, _size, _size, 0, _color, _color, _color, _color, 1);
    draw_set_halign(fa_left);
}

/// Draw GUI: a button. true in the step it is pressed
function demo_button(_x, _y, _w, _h, _text, _on = false)
{
    var _hit = false;
    with (obj_demo)
    {
        for (var _i = 0; _i < array_length(fingers); _i++)
        {
            var _f = fingers[_i];
            if (_f.pressed && point_in_rectangle(_f.x, _f.y, _x, _y, _x + _w, _y + _h)) { _hit = true; _f.pressed = false; _f.use = "button"; }
        }
        array_push(areas, [_x, _y, _x + _w, _y + _h]);
    }
    draw_set_alpha(0.8);
    draw_set_color(_on ? #2F8A5B : #262C36);
    draw_roundrect_ext(_x, _y, _x + _w, _y + _h, 14, 14, false);
    draw_set_alpha(1);
    draw_set_color(c_white);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    var _s = min(1.3, (_w - 14) / max(1, string_width(_text)));
    draw_text_transformed(_x + _w / 2, _y + _h / 2, _text, _s, _s, 0);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    return _hit;
}

/// Says something at the bottom for a while
function demo_say(_text, _seconds = 4)
{
    with (obj_demo) { said = _text; said_until = current_time + _seconds * 1000; }
}

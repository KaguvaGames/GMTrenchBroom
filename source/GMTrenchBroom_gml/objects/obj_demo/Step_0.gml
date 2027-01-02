// a real clock: the same speed at any frame rate
dt = film != "" ? 1 / 60 : min(delta_time / 1000000, 0.1);
time += dt;
shake *= exp(-9 * dt);
dust.step(dt);
if (build != undefined)
{
    build.clock += dt;
    if (film_what == "")
    {
        lamps = clamp((build.clock - build.seconds) / 1.5, 0, 1);
        if (lamps >= 1) { build.clean(); build = undefined; }
    }
}
if (film_what != "") { film_place = demo_film_step(); exit; }
if (film != "" && ++film_frames > 60 * 18) game_end();

// the picture is as large as the window
if (os_browser != browser_not_a_browser && browser_width > 0 && (browser_width != window_get_width() || browser_height != window_get_height())) window_set_size(browser_width, browser_height);
var _ww = window_get_width(), _wh = window_get_height();
if (film == "" && _ww > 0 && _wh > 0 && (_ww != gw || _wh != gh))
{
    gw = _ww;
    gh = _wh;
    surface_resize(application_surface, _ww, _wh);
    var _tall = max(720, 900 * _wh / _ww);        // upright phones get a taller GUI, so that nothing gets too small
    display_set_gui_size(round(_tall * _ww / _wh), round(_tall));
}

// fingers, and the mouse as the first of them. What a button took is not for walking or looking
var _w = display_get_gui_width(), _h = display_get_gui_height();
for (var _i = 0; _i < 5; _i++)
{
    var _f = fingers[_i], _down = device_mouse_check_button(_i, mb_left), _x = device_mouse_x_to_gui(_i), _y = device_mouse_y_to_gui(_i);
    if (_down && !_f.down)
    {
        _f.x = _x;
        _f.y = _y;
        _f.x0 = _x;
        _f.y0 = _y;
        _f.pressed = true;
        _f.from = current_time;
        _f.use = (demo_is_phone() && _x < _w * 0.4 && _y > _h * 0.35) ? "walk" : "look";
        for (var _k = 0; _k < array_length(areas); _k++) if (point_in_rectangle(_x, _y, areas[_k][0], areas[_k][1], areas[_k][2], areas[_k][3])) _f.use = "button";
    }
    else _f.pressed = false;
    _f.dx = _down ? _x - _f.x : 0;
    _f.dy = _down ? _y - _f.y : 0;
    if (_f.down && !_down && _f.use == "look" && point_distance(_f.x, _f.y, _f.x0, _f.y0) < 12 && current_time - _f.from < 300) _f.use = "tap";
    else if (!_down && _f.use != "tap") _f.use = "";
    _f.down = _down;
    if (_down) { _f.x = _x; _f.y = _y; }
}
areas = [];

trenchbroom_update();
if (level == undefined || walker == undefined) exit;

// looking
var _turn = 0, _up = 0, _pad = -1;
for (var _i = 0; _i < gamepad_get_device_count() && _pad < 0; _i++) if (gamepad_is_connected(_i)) _pad = _i;
for (var _i = 0; _i < 5; _i++) if (fingers[_i].use == "look") { _turn -= fingers[_i].dx * 0.28; _up -= fingers[_i].dy * 0.28; }
if (keyboard_check(vk_left)) _turn += 130 * dt;
if (keyboard_check(vk_right)) _turn -= 130 * dt;
if (keyboard_check(vk_pageup)) _up += 80 * dt;
if (keyboard_check(vk_pagedown)) _up -= 80 * dt;
var _f = (keyboard_check(ord("W")) || keyboard_check(vk_up)) - (keyboard_check(ord("S")) || keyboard_check(vk_down)), _s = keyboard_check(ord("D")) - keyboard_check(ord("A"));
var _jump = keyboard_check_pressed(vk_space), _use = keyboard_check_pressed(ord("E"));
if (_f != 0 || _s != 0) keys_seen = true;
if (_pad >= 0)
{
    gamepad_set_axis_deadzone(_pad, 0.2);
    _turn -= gamepad_axis_value(_pad, gp_axisrh) * 170 * dt;
    _up -= gamepad_axis_value(_pad, gp_axisrv) * 120 * dt;
    _f -= gamepad_axis_value(_pad, gp_axislv);
    _s += gamepad_axis_value(_pad, gp_axislh);
    _jump |= gamepad_button_check_pressed(_pad, gp_face1);
    _use |= gamepad_button_check_pressed(_pad, gp_face3);
}
for (var _i = 0; _i < 5; _i++) if (fingers[_i].use == "walk" && fingers[_i].down)
{
    _s += clamp((fingers[_i].x - fingers[_i].x0) / 80, -1, 1);
    _f -= clamp((fingers[_i].y - fingers[_i].y0) / 80, -1, 1);
}
if (want_jump) { _jump = true; want_jump = false; }
if (want_use) { _use = true; want_use = false; }
// what the ground turns, turns with it
yaw += _turn + walker.turned;
pitch = clamp(pitch + _up, -85, 85);

// walking
var _l = max(1, point_distance(0, 0, _f, _s)), _speed = 190 / _l, _vx = (dcos(yaw) * _f + dsin(yaw) * _s) * _speed, _vy = (-dsin(yaw) * _f + dcos(yaw) * _s) * _speed;
if (fly)
{
    walker.x += _vx * 2 * dt * dcos(pitch);
    walker.y += _vy * 2 * dt * dcos(pitch);
    walker.z += dsin(pitch) * _f * 380 * dt;
    walker.vz = 0;
    eye = walker.z;
}
else
{
    if (_jump && walker.on_ground) walker.vz = 270;
    walker.move(_vx, _vy, dt);
    var _far = walker.z - eye;
    eye = (walker.on_ground && abs(_far) < 40) ? eye + _far * (1 - exp(-18 * dt)) : walker.z;
    if (walker.z < level.z1 - 400 || walker.z < (around.lava ?? (around.sea ?? -infinity)) + 6) with (obj_tb_start) { other.walker.x = x; other.walker.y = y; other.walker.z = z; other.walker.vz = 0; }
}

// the button in front, or under the finger
var _ex = walker.x, _ey = walker.y, _ez = eye + 50, _c = dcos(pitch) * 110;
if (_use) use(_ex, _ey, _ez, _ex + dcos(yaw) * _c, _ey - dsin(yaw) * _c, _ez + dsin(pitch) * 110);
for (var _i = 0; _i < 5; _i++)
{
    if (fingers[_i].use != "tap") continue;
    fingers[_i].use = "";
    var _to = trenchbroom_camera_ray(fingers[_i].x / _w, fingers[_i].y / _h);
    use(_ex, _ey, _ez, _ex + _to[0] * 220, _ey + _to[1] * 220, _ez + _to[2] * 220);
}

// triggers and coins
var _in = trenchbroom_touching(level, walker.x, walker.y, walker.z, walker.radius, walker.height);
for (var _i = 0; _i < array_length(_in); _i++) if (_in[_i].instance != noone) with (_in[_i].instance) if (object_index == obj_tb_message) demo_say(text, 0.5);
with (obj_tb_coin) if (point_distance_3d(x, y, z, other.walker.x, other.walker.y, other.walker.z + 28) < 44) { other.coins += worth; demo_say($"A coin worth {worth}!", 2); instance_destroy(); }

if (keyboard_check_pressed(ord("B"))) start_build(6);
if (keyboard_check_pressed(ord("N"))) next_level();
if (keyboard_check_pressed(ord("L"))) lit = !lit;
if (keyboard_check_pressed(ord("F"))) fly = !fly;
if (keyboard_check_pressed(ord("I"))) info = !info;

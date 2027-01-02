var _w = display_get_gui_width(), _h = display_get_gui_height(), _y = 14;
if (level == undefined) { demo_text(20, 20, said); exit; }
var _film = glow != undefined && lit ? glow.finish(_w, _h, film != "") : -1;
if (film_what != "") { demo_film_save(surface_exists(_film) ? _film : application_surface); exit; }
if (film != "")
{
    if (film_frames > 2 && film_frames mod (film == "quick" ? 90 : 2) == 0 && surface_exists(_film)) surface_save(_film, "show/" + string_replace_all(string_format(film_frames div 2, 4, 0), " ", "0") + ".png");
    if (film_frames == 60) show_debug_message($"TB: {level.stats.brushes} brushes, {level.stats.triangles} triangles, loaded in {time_load} ms, light {level.timing.light} ms, {level.light_size} pixels, warnings {level.warnings}");
    exit;
}
if (array_length(shots) == 0)
{
    var _names = ["Light", "Fly", "Info", "Editor", "Build", "Next level"], _on = [lit, fly, info, level.__watch != undefined, build != undefined, false], _x = 14;
    for (var _i = 0; _i < 6; _i++)
    {
        if (demo_button(_x, _y, 110, 54, _names[_i], _on[_i]))
        {
            switch (_i)
            {
                case 0: lit = !lit; level.options.light = lit; trenchbroom_reload(level); break;
                case 1: fly = !fly; break;
                case 2: info = !info; break;
                case 3: setup_editor(); break;
                case 4: start_build(6); break;
                case 5: next_level(); exit;
            }
        }
        _x += 122;
    }
    demo_text(_w - 24, 22, $"Coins {coins}", 1.8, #FFE07A, fa_right);
    draw_set_color(c_white);
    draw_set_alpha(0.7);
    draw_circle(_w / 2, _h / 2, 3, false);
    draw_set_alpha(1);
    if (demo_is_phone())
    {
        if (demo_button(_w - 250, _h - 130, 106, 106, "Use")) want_use = true;
        if (demo_button(_w - 130, _h - 190, 106, 106, "Jump")) want_jump = true;
        draw_set_alpha(0.35);
        var _cx = 150, _cy = _h - 150, _kx = _cx, _ky = _cy;
        for (var _i = 0; _i < 5; _i++) if (fingers[_i].use == "walk") { _cx = fingers[_i].x0; _cy = fingers[_i].y0; _kx = fingers[_i].x; _ky = fingers[_i].y; }
        draw_circle(_cx, _cy, 80, true);
        draw_circle(_kx, _ky, 34, false);
        draw_set_alpha(1);
        if (current_time < 12000) demo_text(_w / 2, _h - 60, "Walk on the left, look on the right, tap a red button", 1.3, c_white, fa_center);
    }
    else if (!keys_seen) demo_text(_w / 2, _h - 60, "W A S D or a gamepad: walk     drag or arrows: look     Space: jump     E or click: press a button", 1.3, c_white, fa_center);
    if (current_time < said_until) demo_text(_w / 2, _h - 170, said, 1.6, c_white, fa_center);
    if (info)
    {
        var _s = level.stats, _t = level.timing;
        demo_text(20, 84, $"{file}, {level.map_format}\n{_s.brushes} brushes, {_s.shown} sides drawn, {_s.hidden} hidden, {_s.triangles} triangles\n"
            + $"loaded in {round(time_load)} ms (text {round(_t.read)}, shapes {round(_t.shapes)}, hiding {round(_t.hidden)}, meshes {round(_t.meshes)})\n"
            + $"{array_length(level.lights ?? [])} lamps and suns, light picture {level.light_size} x {level.light_size}, {round(_t.light)} ms\n{fps} frames a second, {string_format(1000 / max(1, fps_real), 1, 2)} ms of work in each\n"
            + $"you: {round(walker.x)}, {round(walker.y)}, {round(walker.z)}" + (walker.on_ground ? "" : ", in the air"), 1.2);
        for (var _i = 0; _i < min(6, array_length(level.warnings)); _i++) demo_text(20, 260 + _i * 24, level.warnings[_i], 1.1, #FFB070);
    }
}
else if (shot < array_length(shots))
{
    // a few frames for pictures that come later, then a photo
    if (++shot_wait > 20)
    {
        surface_save(application_surface, "gmtrenchbroom_shot_" + shots[shot][5] + ".png");
        shot_wait = 0;
        shot++;
        if (shot >= array_length(shots)) { show_debug_message($"shots done, {fps} fps, load {time_load} ms, light {level.timing.light} ms, warnings {level.warnings}"); game_end(); }
    }
}

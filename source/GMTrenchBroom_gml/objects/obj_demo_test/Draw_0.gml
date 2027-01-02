draw_clear(#101820);
if (ended) exit;
if (stage < array_length(stages))
{
    stage_name = stages[stage][0];
    if (stages[stage][1] == undefined)
    {
        // pictures from files come later in a browser: load all that are needed and look when they are there
        if (waiting == undefined) { waiting = [trenchbroom_load(waiting_files[0]), trenchbroom_load(waiting_files[1], { light: false }), trenchbroom_load(waiting_files[2], { light: false }), trenchbroom_load(waiting_files[3], { light_size: 8, light_max: 4096 }), trenchbroom_load(waiting_files[4], { light: false })]; wait = current_time + 10000; }
        exit_now = true;
        for (var _i = 0; _i < array_length(waiting); _i++) for (var _k = 0; _k < array_length(waiting[_i].textures); _k++) { var _s = waiting[_i].textures[_k].sprite; if (_s != -1 && sprite_get_width(_s) < 8) exit_now = false; }
        if (!exit_now && current_time < wait) exit;
        t_ok(exit_now, "pictures from files");
        // they stay loaded: the browser gives them at once the next time
        stage++;
        exit;
    }
    var _t = get_timer(), _f = failed, _p = passed;
    try { stages[stage][1](); }
    catch (_e) { failed++; t_log($"FAIL {stage_name}: {is_struct(_e) ? _e.longMessage : _e}"); while (surface_get_target() != -1 && surface_get_target() != application_surface) surface_reset_target(); }
    t_log($"{failed == _f ? "ok  " : "BAD "} {stage_name}: {passed - _p} passed, {failed - _f} failed, {round((get_timer() - _t) / 1000)} ms");
    stage++;
    exit;
}
ended = true;
for (var _i = 0; _i < array_length(waiting); _i++) trenchbroom_free(waiting[_i]);
t_log($"checksum {total}");
t_log($"done pass={passed} fail={failed} in {round((get_timer() - began) / 1000000)} s");
t_log("RESULT=" + (failed == 0 ? "PASS" : "FAIL"));
if (os_browser != browser_not_a_browser) t_post("gmtrenchbroom_autotest_log.txt", lines);
else
{
    var _f = file_text_open_write("gmtrenchbroom_autotest_log.txt");
    file_text_write_string(_f, lines);
    file_text_close(_f);
    game_end(failed == 0 ? 0 : 1);
}

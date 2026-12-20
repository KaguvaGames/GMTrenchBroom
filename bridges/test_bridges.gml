// The self-test of the bridges, for the copy of the demo that tools/with_bridges.py makes

function t_bridge_jolt()
{
    var _level = trenchbroom_load("test/walk.map", { scale: 1 / 32, light: false }), _w = jolt_world_create(0, 0, -9.81), _link = trenchbroom_to_jolt(_level, _w);
    t_ok(_link.world_body > 0, "a body for the world");
    var _lift = trenchbroom_find(_level, "lift")[0];
    t_ok(_link.bodies[_lift.index] > 0, "one for the lift");
    // the same rays through both
    var _bad = 0, _hits = 0;
    random_set_seed(9);
    for (var _i = 0; _i < 200; _i++)
    {
        var _a = random_range(-15, 15), _b = random_range(-15, 15), _c = random_range(0.1, 6), _dx = random_range(-12, 12), _dy = random_range(-12, 12), _dz = random_range(-6, 2);
        if (trenchbroom_inside(_level, _a, _b, _c) != undefined) continue;
        var _p = trenchbroom_ray(_level, _a, _b, _c, _a + _dx, _b + _dy, _c + _dz), _q = jolt_raycast(_w, _a, _b, _c, _dx, _dy, _dz, -1, 0, 0);
        if ((_p == undefined) != (_q == undefined)) _bad++;
        else if (_p != undefined) { _hits++; if (point_distance_3d(_p.x, _p.y, _p.z, _q.x, _q.y, _q.z) > 0.03) _bad++; }
    }
    t_ok(_bad <= 2 && _hits > 60, $"{_bad} of {_hits} rays differ between GMJolt and the level");      // an edge may be hit by one only
    // a ball on the floor, one on the lift
    var _s = jolt_shape_create_sphere(0.25), _x = _lift.x, _y = _lift.y;
    var _floor = jolt_body_create(_w, _s, JoltBody.Dynamic, 1, -1, 2, 0, 0, 0), _up = jolt_body_create(_w, _s, JoltBody.Dynamic, _x, _y, 2, 0, 0, 0);
    repeat (180) jolt_world_step(_w, 1 / 60);
    t_near(jolt_body_get(_floor, JoltBodyParam.Z), 0.25, 0.02, "a ball lies on the floor");
    t_near(jolt_body_get(_up, JoltBodyParam.Z), 0.75, 0.02, "a ball lies on the lift");
    for (var _i = 1; _i <= 120; _i++)
    {
        trenchbroom_entity_move(_lift, 0, 0, _i / 40, _i / 4);
        trenchbroom_jolt_follow(_level, _link, 1 / 60);
        jolt_world_step(_w, 1 / 60);
    }
    t_near(jolt_body_get(_up, JoltBodyParam.Z), 3.75, 0.05, "the lift took it up");
    var _hit = jolt_raycast(_w, _x, _y, 8, 0, 0, -8, -1, 0, 0);
    t_ok(_hit != undefined && _hit.z > 3.4, "and is up there");
    trenchbroom_jolt_free(_link);
    _hit = jolt_raycast(_w, 1, -3, 8, 0, 0, -20, -1, 0, 0);
    t_ok(_hit == undefined, "all taken away");
    jolt_destroy_all();
    trenchbroom_free(_level);
}

function t_bridge_render3d()
{
    for (var _path = 0; _path < 2; _path++)
    {
        t_ok(render3d_init(_path == 0 ? Render3DPath.Light : Render3DPath.Filament) == 0, "render3d_init");
        var _level = trenchbroom_load("levels/house.map", { scale: 1 / 32, light: false }), _scene = render3d_scene_create(), _link = trenchbroom_to_render3d(_level, _scene);
        var _names = ["hall", "house"], _v = [[60, -200, 60, -12, -8], [900, 260, 120, 150, -12]], _view = render3d_view_create(_scene, 1280, 720);
        render3d_view_set(_view, Render3DView.Delay, 0);
        t_ok(array_length(_link.lamps) > 3 && _link.nodes[0] > 0, "lamps and nodes");
        for (var _i = 0; _i < 2; _i++)
        {
            var _q = _v[_i], _x = _q[0] / 32, _y = _q[1] / 32, _z = _q[2] / 32, _c = dcos(_q[4]);
            render3d_view_set_camera(_view, _x, _y, _z, _x + dcos(_q[3]) * _c, _y - dsin(_q[3]) * _c, _z + dsin(_q[4]));
            var _s = surface_create(1280, 720);
            repeat (4)
            {
                render3d_update(1 / 60);
                surface_set_target(_s);
                draw_clear(c_black);
                render3d_view_draw(_view, 0, 0);
                surface_reset_target();
            }
            var _min = 255, _max = 0;
            for (var _k = 0; _k < 64; _k++) { var _l = t_light(_s, 80 + (_k mod 8) * 160, 45 + (_k div 8) * 90); _min = min(_min, _l); _max = max(_max, _l); }
            t_ok(_max - _min > 30, $"a picture: {_min} to {_max}");
            t_picture(_s, $"render3d_{_path == 0 ? "light" : "filament"}_{_names[_i]}");
            surface_free(_s);
        }
        var _door = trenchbroom_entities(_level, "obj_tb_door")[0];
        trenchbroom_entity_move(_door, 0, 0, 2);
        trenchbroom_render3d_follow(_level, _link);
        trenchbroom_render3d_free(_link);
        render3d_shutdown();
        trenchbroom_free(_level);
    }
}

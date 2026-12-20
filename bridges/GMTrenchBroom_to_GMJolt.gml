// GMTrenchBroom -> GMJolt: a level as bodies of the physics world. Copy this script into a project that has both extensions.

/// @func trenchbroom_to_jolt(level, world)
/// @desc Makes bodies for everything solid: one that stands still for the world, and a kinematic one for each entity with brushes.
/// @param {Struct.TrenchBroomLevel} level
/// @param {Real} world of jolt_world_create. Jolt counts in metres: load the level with a scale such as 1 / 32
/// @returns {Struct} { world_body, bodies: one for each entity (0: none), shapes }
function trenchbroom_to_jolt(_level, _world)
{
    var _out = { world_body: 0, bodies: array_create(array_length(_level.entities), 0), shapes: [] }, _b = buffer_create(4096, buffer_grow, 4);
    for (var _i = 0; _i < array_length(_level.entities); _i++)
    {
        var _e = _level.entities[_i], _compound = 0;
        if (!_e.solid) continue;
        for (var _k = 0; _k < array_length(_e.brushes); _k++)
        {
            var _q = _level.brushes[_e.brushes[_k]], _count = 0;
            if (!_q.solid) continue;
            buffer_seek(_b, buffer_seek_start, 0);
            for (var _f = 0; _f < array_length(_q.faces); _f++)
            {
                // points relative to the entity, so that the body turns around it
                var _p = _q.faces[_f].points;
                for (var _j = 0; _j < array_length(_p); _j += 3)
                {
                    buffer_write(_b, buffer_f32, _p[_j] - _e.x);
                    buffer_write(_b, buffer_f32, _p[_j + 1] - _e.y);
                    buffer_write(_b, buffer_f32, _p[_j + 2] - _e.z);
                    _count++;
                }
            }
            var _shape = jolt_shape_create_hull(_b, 0, 12, _count);
            if (_shape <= 0) continue;      // thinner than Jolt allows
            if (_compound == 0) _compound = jolt_shape_create_compound();
            jolt_shape_compound_add(_compound, _shape, 0, 0, 0, 0, 0, 0, _e.brushes[_k]);
            array_push(_out.shapes, _shape);
        }
        if (_compound == 0) continue;
        array_push(_out.shapes, _compound);
        // JoltBody.Static is 0, JoltBody.Kinematic is 1
        _out.bodies[_i] = jolt_body_create(_world, _compound, _i == 0 ? 0 : 1, _e.x + _e.move_x, _e.y + _e.move_y, _e.z + _e.move_z, 0, 0, -_e.turn);
    }
    buffer_delete(_b);
    _out.world_body = _out.bodies[0];
    return _out;
}

/// @func trenchbroom_jolt_follow(level, link, seconds)
/// @desc Brings the bodies of doors and lifts where trenchbroom_entity_move put them. Call it before each step of the physics.
/// @param {Struct.TrenchBroomLevel} level
/// @param {Struct} link what trenchbroom_to_jolt returned
/// @param {Real} seconds length of the physics step
function trenchbroom_jolt_follow(_level, _link, _seconds)
{
    for (var _i = 1; _i < array_length(_link.bodies); _i++)
    {
        if (_link.bodies[_i] == 0) continue;
        var _e = _level.entities[_i];
        jolt_body_move_to(_link.bodies[_i], _e.x + _e.move_x, _e.y + _e.move_y, _e.z + _e.move_z, 0, 0, -_e.turn, _seconds);
    }
}

/// @func trenchbroom_jolt_free(link)
/// @desc Takes away the bodies and shapes that trenchbroom_to_jolt made. Before freeing the level.
/// @param {Struct} link
function trenchbroom_jolt_free(_link)
{
    for (var _i = 0; _i < array_length(_link.bodies); _i++) if (_link.bodies[_i] != 0) jolt_body_destroy(_link.bodies[_i]);
    for (var _i = array_length(_link.shapes) - 1; _i >= 0; _i--) jolt_shape_destroy(_link.shapes[_i]);
    _link.bodies = [];
    _link.shapes = [];
}

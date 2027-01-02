/// A golem of blocks: this is its body, its head, arms and legs are entities of their own (obj_tb_golem_part) whose target is the body.
/// It sleeps until somebody comes near, then walks after him. wake: seconds after that
parts = [];
facing = direction;
awake = 0;          // seconds since it woke
phase = 0;
pace = 0;
walker = undefined;
light = undefined;   // at its head
light_to = undefined;
light_wait = 0;
home = x;
tb_entity.solid = false;
trenchbroom_ready = function()
{
    parts = [];
    with (obj_tb_golem_part) if (target == other.id) { array_push(other.parts, id); tb_entity.solid = false; }
    pose(0);
};
/// Puts all its parts in their places
pose = function(_bob)
{
    var _c = dcos(facing), _s = dsin(facing), _ox = x - tb_entity.x, _oy = y - tb_entity.y, _oz = z - tb_entity.z, _go = pace / 62, _w = dsin(phase);
    trenchbroom_entity_move(tb_entity, _ox, _oy, _oz + _bob, facing + _w * 5 * _go);
    for (var _i = 0; _i < array_length(parts); _i++) with (parts[_i])
    {
        var _ahead = 0, _up = _bob, _turn = other.facing;
        if (part == "head") { _up += dsin(other.phase * 2 + 60) * 1.2 * _go; _turn += other.look; }
        else if (part == "arm") { _ahead = -_w * side * 15 * _go + other.angry * 15; _up += other.angry * (7 + 4 * dsin(other.phase * 1.3 + side * 90)); _turn += -_w * 8 * _go; }
        else { _ahead = _w * side * 13 * _go; _up = max(0, dcos(other.phase) * side) * 10 * _go; }
        _ahead *= other.size;
        trenchbroom_entity_move(tb_entity, _ox + _c * _ahead, _oy - _s * _ahead, _oz + _up * other.size, _turn);
    }
};
look = 0;
angry = 0;

if (level == undefined) { draw_clear(#202830); exit; }
if (array_length(shots) > 0 && shot < array_length(shots))
{
    var _s = shots[shot];
    walker.x = _s[0]; walker.y = _s[1]; walker.z = _s[2] - 50; eye = walker.z; yaw = _s[3]; pitch = _s[4]; fly = true;
}
draw_clear(trenchbroom_get_color(level.entities[0], "_fog_color", #96BAD6));
trenchbroom_camera(walker.x, walker.y, eye + 50, yaw, pitch);
// coins first: water and glass go over them
gpu_set_ztestenable(true);
gpu_set_zwriteenable(true);
with (obj_tb_coin) draw_coin();
trenchbroom_draw(level, lit ? 1 : 1.4);
gpu_set_ztestenable(false);
gpu_set_zwriteenable(false);

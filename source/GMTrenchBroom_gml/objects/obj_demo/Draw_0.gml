if (level == undefined) { draw_clear(#202830); exit; }
if (array_length(shots) > 0 && shot < array_length(shots))
{
    var _s = shots[shot];
    walker.x = _s[0]; walker.y = _s[1]; walker.z = _s[2] - 50; eye = walker.z; yaw = _s[3]; pitch = _s[4]; fly = true;
}
draw_clear(trenchbroom_get_color(level.entities[0], "_fog_color", #96BAD6));
var _place = film != "" ? demo_film_place(film_frames / 60) : [walker.x, walker.y, eye + 50, yaw, pitch], _sun = film != "" ? clamp((film_frames / 60 - 0.8) / 1.8, 0, 1) : 1;
trenchbroom_camera(_place[0], _place[1], _place[2], _place[3], _place[4], 74);
// coins first: water and glass go over them
gpu_set_ztestenable(true);
gpu_set_zwriteenable(true);
with (obj_tb_coin) draw_coin();
trenchbroom_draw(level, (lit ? 1 : 1.4) * lerp(0.25, 1, _sun * _sun * (3 - 2 * _sun)));
if (glow != undefined && lit) glow.draw(_place[3], _place[4], time, _sun * _sun * (3 - 2 * _sun));
gpu_set_ztestenable(false);
gpu_set_zwriteenable(false);

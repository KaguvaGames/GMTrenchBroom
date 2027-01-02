clock += demo_dt();
var _a = dsin(clock / max(0.1, seconds) * 360);
trenchbroom_entity_move(tb_entity, far_x * _a, -far_y * _a, 0);

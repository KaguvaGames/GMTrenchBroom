var _dt = min(delta_time / 1000000, 0.1), _on = false;
with (obj_demo) if (walker != undefined && walker.on_ground && walker.ground == other.tb_entity) _on = true;
if (at <= 0 && goes <= 0) { goes = 0; wait = _on ? wait + _dt : 0; if (wait > 0.4) { goes = 1; wait = 0; } }
else if (at >= height && goes >= 0) { goes = 0; wait += _dt; if (wait > stay && !_on) { goes = -1; wait = 0; } }
at = clamp(at + goes * travel * _dt, 0, height);
trenchbroom_entity_move(tb_entity, 0, 0, at);

var _dt = min(delta_time / 1000000, 0.1), _was = at;
if (opens)
{
    at = min(height, at + travel * _dt);
    if (at >= height) { wait -= _dt; if (wait <= 0) opens = false; }
}
else at = max(0, at - travel * _dt);
if (at == _was) exit;
trenchbroom_entity_move(tb_entity, 0, 0, at);
// never down onto somebody
with (obj_demo) if (walker != undefined && !other.opens)
{
    var _hit = trenchbroom_push(level, walker.x, walker.y, walker.z, walker.radius, walker.height);
    if (_hit.hit && _hit.entity == other.tb_entity) { trenchbroom_entity_move(other.tb_entity, 0, 0, _was); other.at = _was; other.open(); }
}

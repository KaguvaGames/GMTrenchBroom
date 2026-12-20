turn = (turn + travel * min(delta_time / 1000000, 0.1)) mod 360;
trenchbroom_entity_move(tb_entity, 0, 0, 0, turn);

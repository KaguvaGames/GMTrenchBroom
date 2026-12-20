/// For the self-test: did it know its variables here already?
saw = variable_instance_exists(id, "title") && variable_instance_exists(id, "speed_up") ? $"{title} {speed_up}" : "";
ready_with = undefined;
trenchbroom_ready = function() { ready_with = variable_instance_exists(id, "target") ? target : undefined; };

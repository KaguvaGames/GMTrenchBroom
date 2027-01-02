/// Runs the self-test: one part in each frame, so that a browser doesn't think it hangs
passed = 0;
failed = 0;
lines = "";
total = 7;
reloads = 0;
stage = 0;
stage_name = "";
wait = 0;
waiting = undefined;
waiting_files = ["levels/house.map", "test/shapes_standard.map", "test/shapes_valve.map", "levels/cathedral.map", "levels/castle.map"];
ended = false;
began = get_timer();
stages = [["shapes", t_shapes], ["hidden", t_hidden], ["things", t_things], ["patches", t_patches], ["editor", t_editor], ["solid", t_solid], ["walk", t_walk], ["broken", t_broken], ["config", t_config], ["reload", t_reload],
    ["", undefined], ["pictures", t_pictures], ["lamp", t_lamp], ["compact", t_compact], ["house", t_house], ["cathedral", t_cathedral], ["large", t_large], ["castle", t_castle], ["forge", t_forge]];
random_set_seed(1);
t_log($"GMTrenchBroom {TRENCHBROOM_VERSION}, GameMaker {GM_runtime_version}, os {os_type}, browser {os_browser}");

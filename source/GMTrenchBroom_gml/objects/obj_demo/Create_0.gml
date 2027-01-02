/// The demo: loads a level made with TrenchBroom and walks through it
game_set_speed(60, gamespeed_fps);
if (os_browser != browser_not_a_browser) window_set_position(0, 0);      // a fixed place: no gap under the picture, so no scrollbars
gw = 0;
gh = 0;
fingers = [];
for (var _i = 0; _i < 5; _i++) array_push(fingers, { x: 0, y: 0, x0: 0, y0: 0, dx: 0, dy: 0, down: false, pressed: false, use: "", from: 0 });
areas = [];
said = "";
said_until = 0;
coins = 0;
info = false;
lit = true;
fly = false;
keys_seen = false;
want_jump = false;   // from the buttons on the screen
want_use = false;
levels = ["levels/cathedral.map", "levels/house.map", "levels/castle.map", "levels/forge.map"];
which = demo_switch("shots") != "" ? 1 : 0;
file = levels[which];
film = demo_switch("show");      // pictures of a way through the cathedral, in the folder show
film_frames = 0;
build = undefined;   // DemoBuild while the level builds itself
lamps = 1;
around = undefined;  // DemoSky
dust = new DemoDust();
shake = 0;
live = undefined;
demo_film_init();
time = 0;

if (film != "") surface_resize(application_surface, film_what != "" ? 2880 : 1920, film_what != "" ? 1620 : 1080);
dt = 1 / 60;
yaw = 0;
pitch = 0;
bob = 0;
eye = 0;            // the eye follows steps softly
time_load = 0;
level = undefined;
glow = undefined;
walker = undefined;
shots = [];
shot = 0;
shot_wait = 0;
depth = 90;         // in front of the room's background (100): with equal depths Android paints the background last, over the level
if (demo_switch("autotest") != "") { instance_create_depth(0, 0, 0, obj_demo_test); instance_destroy(); exit; }

/// Loads the level and puts everything in its place
open = function()
{
    var _t = get_timer();
    var _options = { light_size: which == 1 ? 16 : 8, light_max: 4096 };
    if (film_what == "castle" || film_what == "cathedral") _options.hide_faces = false; // the blocks fly: all their sides are seen
    // the demo draws the sea and the lava itself
    if (which > 1) _options.material = function(_name) { return _name == "demo/water" || _name == "demo/lava" ? { flags: TrenchBroomMaterial.Solid } : undefined; };
    level = trenchbroom_load(file, _options);
    if (level == undefined) { demo_say(trenchbroom_last_error(), 60); exit; }
    time_load = (get_timer() - _t) / 1000;
    trenchbroom_spawn(level);
    walker = new TrenchBroomWalker(level, 0, 0, 8);
    with (obj_tb_start) { other.walker.x = x; other.walker.y = y; other.walker.z = z; other.yaw = direction; }
    eye = walker.z;
    glow = new DemoGlow(level);
    around = new DemoSky(level);
    build = undefined;
    lamps = 1;
};

/// The level builds itself again, block by block
start_build = function(_seconds)
{
    if (build != undefined) build.clean();
    build = new DemoBuild(level, _seconds);
    lamps = 0;
};

/// The other level
next_level = function()
{
    trenchbroom_despawn(level);
    trenchbroom_free(level);
    glow.clean();
    around.clean();
    if (build != undefined) build.clean();
    build = undefined;
    which = (which + 1) mod array_length(levels);
    file = levels[which];
    coins = 0;
    pitch = 0;
    open();
};

/// E, A, or a tap: what is in front of the player?
use = function(_x1, _y1, _z1, _x2, _y2, _z2)
{
    var _hit = trenchbroom_ray(level, _x1, _y1, _z1, _x2, _y2, _z2);
    if (_hit == undefined || _hit.entity.instance == noone) return false;
    with (_hit.entity.instance) if (object_index == obj_tb_button) { press(); return true; }
    return false;
};

/// Tells the editor about the objects of this project, and loads the level again whenever it is saved. From the IDE, on computers
setup_editor = function()
{
    if (os_browser != browser_not_a_browser || demo_is_phone()) { demo_say("This is for computers: start the demo from GameMaker."); exit; }
    var _project = demo_switch("project") != "" ? demo_switch("project") : GM_project_filename, _data = filename_path(_project) + "datafiles/";
    if (_project == "" || !file_exists(_project)) { demo_say("Start the demo from GameMaker: then it knows where your project is.", 8); exit; }
    var _list = trenchbroom_config_project(_project, undefined, { classes: [{ name: "obj_tb_start", size: [-16, -16, 0, 16, 16, 56], description: "Where the player begins" }, { name: "obj_tb_coin", size: [-10, -10, -10, 10, 10, 10], color: [1, 0.8, 0.2], description: "A coin" }] });
    if (_list == undefined) { demo_say(trenchbroom_last_error(), 8); exit; }
    trenchbroom_tool_textures(_data + "textures/");
    var _ok = trenchbroom_watch(level, function(_level, _done) { demo_say(_done ? "The level was saved: here it is" : trenchbroom_last_error(), 3); }, _data + file);
    demo_say($"TrenchBroom knows {array_length(_list)} objects of this project now." + (_ok ? "\nOpen datafiles/" + file + " in it, change it and save: you see it here at once." : ""), 10);
};

if (demo_switch("shots") != "")
{
    // pictures of some places, for a look at the demo on other machines: x, y, z, direction, degrees up, name
    shots = [[60, -200, 60, -12, -8, "hall"], [470, -336, 190, 215, -18, "landing"], [300, -60, 56, 135, 8, "stairs"], [600, -190, 60, -30, 0, "door_outside"], [900, 260, 120, 150, -12, "house"],
        [1150, -40, 150, 200, -35, "pool"], [640, -336, 190, -10, -12, "balcony"], [1010, -420, 120, -35, 5, "lookout"], [200, 260, 80, 80, 0, "window"]];
}
open();
if (demo_switch("project") != "") setup_editor();

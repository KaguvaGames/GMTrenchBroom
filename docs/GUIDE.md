# Guide

- [From an empty editor to walking in GameMaker in 10 minutes](#from-an-empty-editor-to-walking-in-gamemaker-in-10-minutes)
- [Your objects in the editor](#your-objects-in-the-editor)
- [Textures](#textures)
- [Doors, lifts, triggers](#doors-lifts-triggers)
- [Light and fog](#light-and-fog)
- [Walking, rays, pushing](#walking-rays-pushing)
- [Building while the game runs](#building-while-the-game-runs)
- [Shipping: the compact file](#shipping-the-compact-file)
- [How fast it is](#how-fast-it-is)
- [With GMJolt and GMRender3D](#with-gmjolt-and-gmrender3d)
- [What it can't do](#what-it-cant-do)

Every function: [API.md](API.md).

## From an empty editor to walking in GameMaker in 10 minutes

**1. The editor.** Get TrenchBroom from [its releases page](https://github.com/TrenchBroom/TrenchBroom/releases) (free; Windows, macOS, Linux).

**2. Your project.** Copy the scripts `GMTrenchBroom`, `GMTrenchBroom_read`, `GMTrenchBroom_shapes`, `GMTrenchBroom_draw`, `GMTrenchBroom_solid`, `GMTrenchBroom_compact`, `GMTrenchBroom_config` and the shaders `shd_trenchbroom`, `shd_trenchbroom_depth`, `shd_trenchbroom_bake` into it. Put some square pictures into `datafiles/textures/mine/` (PNG, 64 to 512 pixels). In Game Options, Windows (or macOS, Linux), tick **Disable file system sandbox**, so that the game can write the editor's files.

**3. A player.** Make an object `obj_start`. Open its **Asset Tags** and add the tag `TrenchBroom`: it will be a thing you can place in the editor.

**4. Tell the editor about your game.** Run this once, for example in the Create event of an object in your first room, with the game started from GameMaker:

```gml
trenchbroom_config_project(GM_project_filename);
trenchbroom_tool_textures(filename_path(GM_project_filename) + "datafiles/textures/");
```

Start TrenchBroom (again, if it was open). Press *New map*, then *Open preferences*. Under **Games** choose your project's name and set **Game Path** to the `datafiles` folder of your project: click into the field and type or paste it, or take the button beside it.

**5. Build.** Back in *Select Game* choose your game, map format **Valve**, *OK*. There is a floor and a lamp already. Pull up some walls: drag on the floor to make a box, hold Shift and drag a side to resize it. A new box is a red checkerboard: choose a texture at the right under **Face**. Right-click the floor, *Create Point Entity, Obj, start*: the editor sorts objects by the first part of their name, so `obj_start` is `start` under *Obj*. More lamps are under *Light*. Save as `datafiles/levels/first.map`.

**6. Walk.** Back in GameMaker, right-click *Included Files* and add the new files, or restart the IDE if it doesn't show them. Then an object:

```gml
// Create
level = trenchbroom_load("levels/first.map");
if (level == undefined) show_error(trenchbroom_last_error(), true);
trenchbroom_spawn(level);
var _start = instance_find(obj_start, 0);
player = new TrenchBroomWalker(level, _start.x, _start.y, _start.z);
yaw = _start.direction;
pitch = 0;

// Step
var _time = delta_time / 1000000;
yaw += (keyboard_check(vk_left) - keyboard_check(vk_right)) * 120 * _time;
var _go = (keyboard_check(ord("W")) - keyboard_check(ord("S"))) * 200, _side = (keyboard_check(ord("D")) - keyboard_check(ord("A"))) * 200;
if (keyboard_check_pressed(vk_space) && player.on_ground) player.vz = 270;
player.move(dcos(yaw) * _go + dsin(yaw) * _side, -dsin(yaw) * _go + dcos(yaw) * _side, _time);

// Draw
draw_clear(c_black);
trenchbroom_camera(player.x, player.y, player.z + 50, yaw, pitch);
trenchbroom_draw(level);

// Clean Up
trenchbroom_free(level);
```

Press F5 and walk.

## Places, sizes, angles

| In the editor | In the game |
|---|---|
| x | x |
| y (up in the top view) | -y, because GameMaker's y goes down |
| z (up) | z |
| angle 0, 90, 180, 270 | direction 0, 90, 180, 270 |

All times the option `scale`: `trenchbroom_load(file, { scale: 1 / 32 })` turns 32 units of the editor into 1. A person is about 56 units high, a door 104, a comfortable step 8 to 16.

## Your objects in the editor

`trenchbroom_config_project` reads your project file and writes what TrenchBroom needs. Which objects it takes:

- objects with the asset tag **TrenchBroom** become things you place (points),
- objects with the asset tag **TrenchBroom Brush** become things you build out of boxes: doors, lifts, triggers,
- if no object has such a tag, all of them become points.

Their **Variable Definitions** appear as properties with their values, lists as choices, and colours as colours. Expressions can't be shown and are left out. Run it again when you add objects or variables, and press F6 in TrenchBroom (*Reload Entity Definitions*).

More than that (a box of the right size, a text, entities that aren't objects) goes into the option `classes`; [API.md](API.md#trenchbroom_config) shows the fields:

```gml
trenchbroom_config_project(GM_project_filename, undefined, { classes: [
    { name: "obj_frog", size: [-16, -16, 0, 16, 16, 40], color: [0.3, 1, 0.3], description: "Jumps at you" }
] });
```

**In the game**, `trenchbroom_spawn(level)` makes an instance of each entity whose class is an object. Already in its Create event the instance has

- all its properties as variables. `"12"` becomes a number, the name of an asset becomes the asset, `255 128 0` stays a text unless the game knows better: load the level with `{ fgd: "yourgame.fgd" }` (the file `trenchbroom_config_project` wrote, copied into your included files) and each value gets the kind its definition says,
- `x`, `y`, `z`, `direction`, and `image_angle` for points,
- `tb_entity`, its entity, and `tb_level`.

When all are there, `target` holds the **instance** it points at, or `noone`, and the method `trenchbroom_ready` is called where you made one. In the editor: give the door a `targetname`, the button a `target` with the same text, and an arrow shows the connection.

Don't call a property like a built-in variable (`speed`, `depth`, `visible`) unless you mean that variable: an instance with `speed` 90 flies off.

Entities without an object, such as lamps, are read with `trenchbroom_entities(level, "light*")`, `trenchbroom_find(level, "name")` and `trenchbroom_get(entity, "key")`.

## Textures

A texture called `demo/brick` is looked for in this order:

1. what your function `material` says: `trenchbroom_load(file, { material: function(_name) { if (_name == "demo/lava") return { sprite: spr_lava, flags: TrenchBroomMaterial.Shown }; } })`,
2. a sprite with the last part of the name, `brick`,
3. the included file `textures/demo/brick.png`,
4. a checkerboard, and a line in `level.warnings`.

The editor needs the PNG files in any case. It shows one collection for each folder inside `textures`.

Some names mean something (the last part counts):

| Name | Drawn | Solid | |
|---|---|---|---|
| `clip` | no | yes | a wall nobody sees |
| `skip`, `nodraw`, `caulk`, `sky...` | no | yes | sides you don't want drawn; behind sky you see what the game drew before the level |
| `trigger` | no | no | a place that does something |
| `hint`, `origin` | no | no | |
| `glass...` | see-through, 35 % | yes | |
| `water...` | see-through, 60 % | no | |
| `hole_...` | with holes | yes | fences: what is transparent in the picture is empty |

`trenchbroom_tool_textures` writes pictures for the first ones.

## Doors, lifts, triggers

In the editor, select the boxes of the door, right-click, *Create Brush Entity, Obj*, your object. Its variables are at the right under **Entity**. In the game it moves with one function; drawing, rays and walkers follow:

```gml
// Step of obj_door. open, height and speed_up are its own variables
at = clamp(at + (open ? 1 : -1) * speed_up * delta_time / 1000000, 0, height);
trenchbroom_entity_move(tb_entity, 0, 0, at);
```

The last argument turns it around its middle, or around its property `origin`. A walker who stands on it is carried and turned.

An entity isn't solid when its class begins with `trigger`, when all its boxes have the texture `trigger`, or with the property `_solid` 0. Which ones somebody is in:

```gml
var _in = trenchbroom_touching(level, player.x, player.y, player.z, player.radius, player.height);
for (var _i = 0; _i < array_length(_in); _i++) if (_in[_i].instance != noone) with (_in[_i].instance) on_touch();
```

## Light and fog

The first `trenchbroom_draw` works out the light of all lamps, with shadows, and keeps it in one picture. After that a lamp costs nothing. Doors and lifts are lit where they stand in the editor and throw no shadow, unless they have the property `_shadow` 1.

| Entity | Properties |
|---|---|
| `light` | `light`: how far it shines, in units (300); `_color` |
| `light_spot` | also `mangle` (direction and degrees up) or `target`; `_cone`: its width in degrees (60), `_softcone`: its bright middle (40) |
| the world | `_minlight` (16): light everywhere; `_sunlight` (0 to 300), `_sun_mangle` (direction and degrees up, such as `45 -60 0`), `_sunlight_color`; `_sunlight2`: light from the whole sky, with soft shadows; `_fog_color`, `_fog_start`, `_fog_end` |

A level without any lamp is bright everywhere. `light_size` is the size of one spot of the light picture (16 units): 8 gives sharper shadows and a picture four times as large. Objects aren't lit by it; `trenchbroom_light_at(level, x, y, z)` tells the brightness for them.

## Walking, rays, pushing

`TrenchBroomWalker` is a standing capsule that slides along walls, climbs steps (18 units), stands on slopes up to 46 degrees, falls, and rides on lifts. `move(vx, vy, seconds)` takes a speed, not a distance. It plays the same at 30, 60 and 144 steps a second.

`trenchbroom_ray` finds the first solid thing on a line: shots, sight, what the player looks at. `trenchbroom_push` pushes a ball or a capsule out of the walls, for characters you move yourself. All work with the exact shapes.

## Building while the game runs

```gml
// Create, after loading. Computers only, with the file system sandbox off
trenchbroom_watch(level, undefined, filename_path(GM_project_filename) + "datafiles/levels/first.map");
// Step
trenchbroom_update();
```

Each time you save in TrenchBroom, the level is there in the game. Instances of entities you didn't touch stay as they are, doors stay open; only changed ones are made again. If the file can't be read, the old level stays.

## Shipping: the compact file

Cutting shapes and baking light take time that a player shouldn't wait for. `trenchbroom_save` writes a file with the finished triangles, shapes and light:

```gml
// once, on your computer, in a Draw event
trenchbroom_save(level, "first.tbl");
```

It lands in the save area; copy it to your included files and load it with `trenchbroom_load` like any level. Textures aren't in it. The .map file doesn't have to be in the finished game.

## How fast it is

Measured on a Mac mini (Apple silicon) with the self-test, normal VM build, 2026-12-19:

| | The demo level, 114 brushes | 3000 brushes, 18,000 sides |
|---|---|---|
| Loading the .map file | 130 ms | 1.9 s |
| Light, at the first draw | 18 ms | 88 ms of processor time |
| Reading the compact file | | 0.2 s (595 KB) |

In the level of 3000 brushes, 8074 of the 18,000 sides touch another brush and are left out, so 45 % less has to be drawn.

A step of a walker takes about 0.1 ms there, and a ray of 900 units 0.035 ms.

In a browser (Edge on a Windows PC that was busy with other work) 960 brushes took 0.65 s and their compact file 0.15 s. The demo level took 0.7 s there, part of it spent asking for the sizes of its textures. Real phones have not been measured.

## With GMJolt and GMRender3D

`bridges/` has a script for each. Copy it into a project that has both extensions, and load the level with a scale such as `1 / 32`: both count in metres.

- **GMJolt** (physics): `link = trenchbroom_to_jolt(level, world)` makes one body for the world and one for each door or lift. Before each physics step `trenchbroom_jolt_follow(level, link, 1 / 60)`.
- **GMRender3D**: `link = trenchbroom_to_render3d(level, scene)` makes nodes, materials and lamps; the light is live then, not baked. Once a step `trenchbroom_render3d_follow(level, link)`.

## What it can't do

- No compiled levels (.bsp), no models inside the level, no animated textures.
- Hidden sides are taken away only when other boxes of the world cover them completely. There is no further hiding of rooms you can't see: the whole level is drawn each frame, in a few calls.
- The baked light is direct light only. Nothing is lit by a wall that a lamp shines on; use `_minlight` or `_sunlight2` for that.
- The light of a door stays the same when it moves.
- In a browser, files can't be watched, and the editor's configuration can't be written.
- In a browser, the game stands still for a moment for each texture that a `.map` file uses, while the server answers: the size of the picture is needed. A compact file knows the sizes, so ship that one, or put the textures into the game as sprites. Textures from files show as grey squares until they have arrived.

# GMTrenchBroom API

Written by `tools/make_api_docs.py` from the comments in the scripts; edit those, not this file.

## Levels and entities

Script `GMTrenchBroom`.

### enum TrenchBroomMaterial

| Member | Value | |
|---|---|---|
| Shown | 1 | it is drawn |
| Solid | 2 | things bump into it |
| SeeThrough | 4 | drawn after the rest, mixed with what is behind it (its "alpha") |
| Holes | 8 | a picture with empty places, such as a fence |

### trenchbroom_last_error

`trenchbroom_last_error()`

Says why the last function that returned undefined or false did so.

Returns `String`

### trenchbroom_load

`trenchbroom_load(file, options = undefined)`

Loads a level: a .map file of TrenchBroom (Standard, Valve 220, Quake 2 and Quake 3 faces, patches) or a compact file from trenchbroom_save. Nothing is drawn or created yet: see trenchbroom_draw and trenchbroom_spawn.

- `file` (String) an included file, or a file of the save area
- `[options]` (Struct) scale (1), textures ("textures", the folder of the pictures), texture_size (64, of missing pictures), material (a function: texture name -> struct or undefined), hide_faces (true), light (true), light_size (16), light_max (2048), patch_steps (0: by itself), fgd (a file that says which values are numbers), omitted (false: layers "omitted from export" stay out)

Returns `Struct.TrenchBroomLevel` undefined when it failed: trenchbroom_last_error()

### trenchbroom_load_buffer

`trenchbroom_load_buffer(buffer, options = undefined)`

The same from a buffer that holds the whole file. The buffer stays yours.

- `buffer` (Id.Buffer)
- `[options]` (Struct)

Returns `Struct.TrenchBroomLevel`

### trenchbroom_load_string

`trenchbroom_load_string(text, options = undefined)`

The same from the text of a .map file.

- `text` (String)
- `[options]` (Struct)

Returns `Struct.TrenchBroomLevel`

### trenchbroom_free

`trenchbroom_free(level)`

Frees the meshes, pictures and light of a level. Its instances stay: see trenchbroom_despawn.

- `level` (Struct.TrenchBroomLevel)

### struct TrenchBroomLevel

`new TrenchBroomLevel(options = undefined)`

A level. Made by trenchbroom_load. Read its fields, don't write them.

- `[options]` (Struct)

| Field | Starts as | |
|---|---|---|
| options | `options ?? {}` |  |
| file | `""` |  |
| scale | `options[$ "scale"] ?? 1` |  |
| valid | `true` |  |
| warnings | `[]` | texts about what was left out or looks wrong |
| entities | `[]` | TrenchBroomEntity; the first is the world |
| brushes | `[]` | all shapes |
| textures | `[]` | { name, width, height, sprite, flags, alpha, ... } |
| groups | `[]` | layers and groups: { id, name, is_layer, parent, omitted } |
| patches | `[]` |  |
| map_format | `""` | "Standard" or "Valve" |
| x1 | `0; y1 = 0; z1 = 0; x2 = 0; y2 = 0; z2 = 0` | the box around everything |
| timing | `{ read: 0, shapes: 0, hidden: 0, meshes: 0, light: 0, all: 0 }` | milliseconds |
| stats | `{ brushes: 0, faces: 0, shown: 0, hidden: 0, triangles: 0 }` |  |
| lights | `undefined` |  |
| light_size | `0` | pixels of the light picture's side, 0: none |
| light_unit | `0` | game units of one of its pixels |
| light_sprite | `-1` |  |
| light_surface | `-1` |  |
| light_ready | `false` |  |

### struct TrenchBroomEntity

`new TrenchBroomEntity(level, index)`

A thing of a level: a point such as a lamp, or something with brushes such as a door. Read its values with trenchbroom_get.

- `level` (Struct.TrenchBroomLevel)
- `index` (Real)

| Field | Starts as | |
|---|---|---|
| level | `level` |  |
| index | `index` | its place in level.entities |
| classname | `""` |  |
| names | `[]` | the properties as the editor wrote them, as texts. Two lists, because some names can't be fields in a browser |
| values | `[]` |  |
| x | `0` | its "origin"; for brushes without one, the middle of the box around them |
| y | `0` |  |
| z | `0` |  |
| angle | `0` | direction, as GameMaker's |
| pitch | `0` | degrees up |
| roll | `0` |  |
| brushes | `[]` | places in level.brushes |
| meshes | `[]` | { texture, vertices, buffer, offset, count, double_sided } |
| x1 | `0; y1 = 0; z1 = 0; x2 = 0; y2 = 0; z2 = 0` | the box around its brushes, before it is moved |
| layer_name | `""` |  |
| group_name | `""` |  |
| instance | `noone` |  |
| solid | `true` | walls and rays stop at it. false: a trigger |
| shown | `true` |  |
| move_x | `0` | how far it was moved from where the editor has it: trenchbroom_entity_move |
| move_y | `0` |  |
| move_z | `0` |  |
| turn | `0` | degrees around z, around (x, y) |

### trenchbroom_get

`trenchbroom_get(entity, name, default = undefined)`

A property of an entity as the editor wrote it: a text.

- `entity` (Struct.TrenchBroomEntity)
- `name` (String)
- `[default]` (Any) when the entity doesn't have it. Default: undefined

Returns `String`

### trenchbroom_get_real

`trenchbroom_get_real(entity, name, default = 0)`

A property as a number.

- `entity` (Struct.TrenchBroomEntity)
- `name` (String)
- `[default]` (Real) when it isn't there or isn't a number

Returns `Real`

### trenchbroom_get_numbers

`trenchbroom_get_numbers(entity, name, default = undefined)`

A property with several numbers, such as "64 0 128": an array.

- `entity` (Struct.TrenchBroomEntity)
- `name` (String)
- `[default]` (Array<Real>) when it isn't there or holds something else

Returns `Array<Real>`

### trenchbroom_get_color

`trenchbroom_get_color(entity, name, default = c_white)`

A property with a colour, "255 128 0" or "1 0.5 0", as a colour of GameMaker.

- `entity` (Struct.TrenchBroomEntity)
- `name` (String)
- `[default]` (Constant.Color)

Returns `Constant.Color`

### trenchbroom_entities

`trenchbroom_entities(level, classname = "*")`

The entities of a class, or all but the world.

- `level` (Struct.TrenchBroomLevel)
- `[classname]` (String) a name, or its beginning and a star: "light*"

Returns `Array<Struct.TrenchBroomEntity>`

### trenchbroom_find

`trenchbroom_find(level, targetname)`

The entities with this "targetname".

- `level` (Struct.TrenchBroomLevel)
- `targetname` (String)

Returns `Array<Struct.TrenchBroomEntity>`

### trenchbroom_targets

`trenchbroom_targets(entity, name = "target")`

The instances an entity points at: those whose "targetname" is what its "target" says. The editor draws this as an arrow.

- `entity` (Struct.TrenchBroomEntity)
- `[name]` (String) default "target"

Returns `Array<Id.Instance>`

### trenchbroom_spawn

`trenchbroom_spawn(level, depth = 0, classes = undefined)`

Makes an instance for each entity whose class is an object of the game. Before its Create event it gets all its properties as variables, and also z, direction, image_angle (of points), tb_entity and tb_level. When all are there, variables such as target hold the instance they point at (noone: there is none), and the method trenchbroom_ready is called where it exists.

- `level` (Struct.TrenchBroomLevel)
- `[depth]` (Real) default 0
- `[classes]` (Struct) other objects for some classes: { monster_frog: obj_frog }. -1: none

Returns `Array<Id.Instance>`

### trenchbroom_despawn

`trenchbroom_despawn(level)`

Destroys the instances that trenchbroom_spawn made for this level.

- `level` (Struct.TrenchBroomLevel)

### trenchbroom_entity_move

`trenchbroom_entity_move(entity, x, y, z, turn = 0)`

Moves the brushes of an entity (a door, a lift): how far from where the editor has them, and degrees around z. Drawing, rays and walkers follow at once; who stands on it is carried along.

- `entity` (Struct.TrenchBroomEntity)
- `x` (Real)
- `y` (Real)
- `z` (Real)
- `[turn]` (Real) counterclockwise as GameMaker's directions, around the entity's x and y

### trenchbroom_watch

`trenchbroom_watch(level, callback = undefined, file = undefined)`

Loads the level again whenever its file is saved, on computers: build while you play. Call trenchbroom_update every step. The level struct stays the same. Instances of entities that changed are made again, all others stay as they are. The editor saves into your project, so watch that file: filename_path(GM_project_filename) + "datafiles/level.map". This needs "Disable file system sandbox" in the Game Options of your platform. Leave watching out of the finished game.

- `level` (Struct.TrenchBroomLevel)
- `[callback]` (Function) called with (level, ok) after each try
- `[file]` (String) default: the file it was loaded from

Returns `Bool`

### trenchbroom_unwatch

`trenchbroom_unwatch(level)`

Stops watching the file.

- `level` (Struct.TrenchBroomLevel)

### trenchbroom_update

`trenchbroom_update()`

Looks whether a watched file was saved. Call it once in a step.

### trenchbroom_reload

`trenchbroom_reload(level, file = undefined)`

Loads the file of a level again into the same struct. When it can't be read, the level stays as it was and the answer is false.

- `level` (Struct.TrenchBroomLevel)
- `[file]` (String) default: the file it was loaded from

Returns `Bool`

## Drawing and light

Script `GMTrenchBroom_draw`.

### trenchbroom_camera

`trenchbroom_camera(x, y, z, direction, pitch, fov = 70, aspect = undefined, near = 2, far = 16000)`

Looks from a place: for the Draw event, before trenchbroom_draw. It works the same on every platform; setting the projection yourself with matrix_set is upside down on some of them.

- `x` (Real)
- `y` (Real)
- `z` (Real)
- `direction` (Real) GameMaker's: 0 is along x, 90 is up in the room
- `pitch` (Real) degrees up
- `[fov]` (Real) degrees from the bottom to the top of the picture. Default 70
- `[aspect]` (Real) width / height. Default: that of the surface that is drawn to
- `[near]` (Real) default 2
- `[far]` (Real) default 16000

### trenchbroom_camera_ray

`trenchbroom_camera_ray(x, y)`

The way from the camera of trenchbroom_camera through a point of its picture, for taps and clicks.

- `x` (Real) 0 is the left side of the picture, 1 the right
- `y` (Real) 0 is the top, 1 the bottom

Returns `Array<Real>` x, y, z with the length 1

### trenchbroom_fog

`trenchbroom_fog(level, color, start, end)`

Fog for trenchbroom_draw. Without this call the world's properties fog_color, fog_start and fog_end count.

- `level` (Struct.TrenchBroomLevel)
- `color` (Constant.Color)
- `start` (Real) distance where it begins
- `end` (Real) distance where nothing else is seen. 0: no fog

### trenchbroom_draw

`trenchbroom_draw(level, bright = 1)`

Draws the whole level: the world and all entities with brushes, where they are now. Set a camera first (trenchbroom_camera), and have a depth buffer (any surface has one; application_surface too). The first call works out the light.

- `level` (Struct.TrenchBroomLevel)
- `[bright]` (Real) brightness, default 1

### trenchbroom_draw_entity

`trenchbroom_draw_entity(entity, bright = 1)`

Draws only the brushes of one entity.

- `entity` (Struct.TrenchBroomEntity)
- `[bright]` (Real)

### trenchbroom_entity_matrix

`trenchbroom_entity_matrix(e)`

The matrix that puts the brushes of an entity where they are now, for your own drawing.

- `entity` (Struct.TrenchBroomEntity)

Returns `Array<Real>`

### trenchbroom_light

`trenchbroom_light(level)`

Works out the light of all lamps with their shadows and keeps it in a picture. trenchbroom_draw does it by itself the first time; call it in a Draw event when you want it earlier, or again after you changed level.lights.

- `level` (Struct.TrenchBroomLevel)

Returns `Bool`

### trenchbroom_light_at

`trenchbroom_light_at(level, x, y, z)`

How bright it is at a place, for things that aren't part of the level: sprites, characters. Looks at every lamp, with the walls between: once in a step for a few things is fine, not for hundreds.

- `level` (Struct.TrenchBroomLevel)
- `x` (Real)
- `y` (Real)
- `z` (Real)

Returns `Array<Real>` red, green, blue. 1 is the picture as it is, more is brighter

## Bumping into things

Script `GMTrenchBroom_solid`.

### trenchbroom_ray

`trenchbroom_ray(level, x1, y1, z1, x2, y2, z2, ignore = undefined, only_seen = false)`

The first solid thing on a line: walls, doors and lifts where they are now.

- `level` (Struct.TrenchBroomLevel)
- `x1` (Real)
- `y1` (Real)
- `z1` (Real)
- `x2` (Real)
- `y2` (Real)
- `z2` (Real)
- `[ignore]` (Struct.TrenchBroomEntity) an entity it goes through
- `[onlyseen]` (Bool) true: go through what light goes through too: glass, fences, clip, sky. Default false

Returns `Struct` undefined: nothing. Otherwise { x, y, z, nx, ny, nz, part (0 to 1 of the way), entity, brush, texture, inside }

### trenchbroom_inside

`trenchbroom_inside(level, x, y, z)`

The shape a place is in: a wall, or water.

- `level` (Struct.TrenchBroomLevel)
- `x` (Real)
- `y` (Real)
- `z` (Real)

Returns `Struct` undefined: in the open. Otherwise { entity, brush, texture, solid }

### trenchbroom_push

`trenchbroom_push(level, x, y, z, radius, height = undefined)`

Pushes something round out of the walls. A ball, or a standing capsule when the height is more than two radii.

- `level` (Struct.TrenchBroomLevel)
- `x` (Real)
- `y` (Real)
- `z` (Real) its lowest point
- `radius` (Real)
- `[height]` (Real) default: a ball

Returns `Struct` { x, y, z, hit, nx, ny, nz, entity, stuck }: the free place; the way out of the deepest wall; stuck: there is no room

### trenchbroom_touching

`trenchbroom_touching(level, x, y, z, radius, height = undefined)`

The triggers (entities that aren't solid) that something round is in.

- `level` (Struct.TrenchBroomLevel)
- `x` (Real)
- `y` (Real)
- `z` (Real) its lowest point
- `radius` (Real)
- `[height]` (Real)

Returns `Array<Struct.TrenchBroomEntity>`

### struct TrenchBroomWalker

`new TrenchBroomWalker(level, x, y, z, options = undefined)`

Somebody who walks in a level: slides along walls, climbs steps, stands on slopes, falls, rides on lifts. Give it a speed each step with move(); read x, y, z (the soles of the feet) and on_ground.

- `level` (Struct.TrenchBroomLevel)
- `x` (Real)
- `y` (Real)
- `z` (Real)
- `[options]` (Struct) radius (16), height (56), step (18, the highest step), slope (46, the steepest ground in degrees), gravity (800). All times the scale of the level when you don't give them

| Field | Starts as | |
|---|---|---|
| level | `level` |  |
| x | `x` |  |
| y | `y` |  |
| z | `z` |  |
| vz | `0` | speed up. To jump: if (walker.on_ground) walker.vz = 300; |
| radius | `o[$ "radius"] ?? 16 * _s` |  |
| height | `o[$ "height"] ?? 56 * _s` |  |
| step | `o[$ "step"] ?? 18 * _s` |  |
| slope | `dcos(_o[$ "slope"] ?? 46)` |  |
| gravity_z | `o[$ "gravity"] ?? 800 * _s` |  |
| on_ground | `false` |  |
| ground | `undefined` | the entity it stands on |
| turned | `0` | degrees the ground turned it in the last move |
| stuck | `false` | squeezed: no room |

## The compact file

Script `GMTrenchBroom_compact`.

### trenchbroom_save

`trenchbroom_save(level, file, with_light = true)`

Writes the compact file. Load it with trenchbroom_load as any level. Patches, hidden faces and all collision are in it; pictures aren't.

- `level` (Struct.TrenchBroomLevel)
- `file` (String)
- `[withlight]` (Bool) default true: the finished light picture goes in, so that the player's device doesn't have to work it out. Then call this where drawing works, such as a Draw event. false: a smaller file, and the light is worked out after loading

Returns `Bool`

### trenchbroom_save_buffer

`trenchbroom_save_buffer(level, with_light = true)`

The same into a new buffer, which is yours.

- `level` (Struct.TrenchBroomLevel)
- `[withlight]` (Bool)

Returns `Id.Buffer` undefined when it failed

## The editor's configuration

Script `GMTrenchBroom_config`. For development only: a finished game can leave it out, unless it uses the option `fgd`.

### trenchbroom_config_folder

`trenchbroom_config_folder()`

The folder where TrenchBroom of this user looks for games, with a slash at the end. "" where there is none.

Returns `String`

### trenchbroom_config_project

`trenchbroom_config_project(project, folder = undefined, options = undefined)`

Reads the objects of a GameMaker project and writes the configuration: each object becomes an entity with its Variable Definitions as properties. Objects with the asset tag "TrenchBroom" become points, those with "TrenchBroom Brush" things with a shape (doors, lifts, triggers). Without any such tag all objects become points. Needs "Disable file system sandbox" in the Game Options of your platform.

- `project` (String) the .yyp file. When you start the game from GameMaker it is GM_project_filename
- `[folder]` (String) where to write. Default: TrenchBroom's own folder for this user, and a folder in it with the project's name
- `[options]` (Struct) name (shown in the editor), classes (more entities, or other looks for objects: see trenchbroom_config), textures ("textures"), bounds (4096, how far the editor's 2D views go)

Returns `Array<Struct>` the list of entities it wrote, undefined when it failed

### trenchbroom_config

`trenchbroom_config(folder, name, classes, options = undefined)`

Writes a game configuration for TrenchBroom: GameConfig.cfg, the entity list, an icon, a first map and pictures of the tool textures. Then in the editor: Preferences, Games, your game, "Game Path" = the datafiles folder of your project.

- `folder` (String) made when it isn't there. The editor finds it in trenchbroom_config_folder() + a name
- `name` (String) shown in the editor
- `classes` (Array<Struct>) one struct for each entity: name, type ("point" or "brush"), description, color ([0-1, 0-1, 0-1]), size ([x1, y1, z1, x2, y2, z2] for points), model (a file below the game path), properties: an array of { name, type, title, value, choices } where type is string, integer, float, color255, choices ([[value, text], ...]), flags ([[1, text, on], ...]), target_source or target_destination
- `[options]` (Struct) textures ("textures"), bounds (4096)

Returns `Bool`

### trenchbroom_tool_textures

`trenchbroom_tool_textures(folder)`

Writes pictures of the textures with a meaning (clip, skip, trigger, sky and a floor) into the folder "tools" of your textures, so that the editor can show them.

- `folder` (String) the folder of your textures: filename_path(GM_project_filename) + "datafiles/textures/"

Returns `Bool`

### trenchbroom_fgd_text

`trenchbroom_fgd_text(classes)`

The text of an entity list (.fgd) for the editor: your classes, and the lamps and world values that this extension knows.

- `classes` (Array<Struct>) see trenchbroom_config

Returns `String`

### trenchbroom_fgd_read

`trenchbroom_fgd_read(file)`

Reads which properties the entities of an .fgd file have. The option "fgd" of trenchbroom_load uses it to give variables the right kind of value: numbers, colours, assets.

- `file` (String)

Returns `Struct` for each class an array of [property, type], with those of its base classes. undefined when it can't be read

## Bridge to GMJolt

`bridges/GMTrenchBroom_to_GMJolt.gml`, only for projects with both extensions.

### trenchbroom_to_jolt

`trenchbroom_to_jolt(level, world)`

Makes bodies for everything solid: one that stands still for the world, and a kinematic one for each entity with brushes.

- `level` (Struct.TrenchBroomLevel)
- `world` (Real) of jolt_world_create. Jolt counts in metres: load the level with a scale such as 1 / 32

Returns `Struct` { world_body, bodies: one for each entity (0: none), shapes }

### trenchbroom_jolt_follow

`trenchbroom_jolt_follow(level, link, seconds)`

Brings the bodies of doors and lifts where trenchbroom_entity_move put them. Call it before each step of the physics.

- `level` (Struct.TrenchBroomLevel)
- `link` (Struct) what trenchbroom_to_jolt returned
- `seconds` (Real) length of the physics step

### trenchbroom_jolt_free

`trenchbroom_jolt_free(link)`

Takes away the bodies and shapes that trenchbroom_to_jolt made. Before freeing the level.

- `link` (Struct)

## Bridge to GMRender3D

`bridges/GMTrenchBroom_to_GMRender3D.gml`, only for projects with both extensions.

### trenchbroom_to_render3d

`trenchbroom_to_render3d(level, scene, options = undefined)`

Makes nodes for the world and for each entity with brushes, materials with the level's pictures, and lights for its lamps. The light is that of GMRender3D then, not the baked one.

- `level` (Struct.TrenchBroomLevel) load it with a scale such as 1 / 32: GMRender3D counts in metres. The option light: false saves time
- `scene` (Real) of render3d_scene_create
- `[options]` (Struct) lamps (true), shadows (4: how many lamps throw shadows, the strongest first; suns always do), roughness (0.9), material: a function (texture of the level) -> a material of yours, or undefined

Returns `Struct` { nodes: one for each entity (0: none), lamps, materials, meshes, textures }

### trenchbroom_render3d_follow

`trenchbroom_render3d_follow(level, link)`

Brings the nodes of doors and lifts where trenchbroom_entity_move put them. Call it once a step.

- `level` (Struct.TrenchBroomLevel)
- `link` (Struct) what trenchbroom_to_render3d returned

### trenchbroom_render3d_free

`trenchbroom_render3d_free(link)`

Takes away the nodes, meshes, materials and lamps that trenchbroom_to_render3d made. Before freeing the level.

- `link` (Struct)

// GMTrenchBroom 1.0.0 by Kaguva Games: levels made with the free 3D level editor TrenchBroom, in GameMaker.
// This script has the level, its entities and their properties. Not made or endorsed by the makers of TrenchBroom or by YoYo Games.
//
// Places: the editor's (x, y, z) is (x, -y, z) in the game, times the option "scale". z goes up, and an angle of the editor is
// GameMaker's direction: 0 is right, 90 is up in the 2D room.

#macro TRENCHBROOM_VERSION "1.0.0"
#macro __TRENCHBROOM_MAGIC 0x42544D47        // "GMTB"
#macro __TRENCHBROOM_FORMAT 2                // of the compact file
#macro __TRENCHBROOM_FAR 131072              // no level is larger than this, in the editor's units
#macro __TRENCHBROOM_STRIDE 44               // bytes of a corner: place, normal, colour, texture place, light place

/// What a texture means (bits)
enum TrenchBroomMaterial
{
    Shown = 1,          // it is drawn
    Solid = 2,          // things bump into it
    SeeThrough = 4,     // drawn after the rest, mixed with what is behind it (its "alpha")
    Holes = 8           // a picture with empty places, such as a fence
}

/// @func trenchbroom_last_error()
/// @desc Says why the last function that returned undefined or false did so.
/// @returns {String}
function trenchbroom_last_error()
{
    return __trenchbroom_state().error;
}

/// @ignore
function __trenchbroom_state()
{
    static _state = { error: "", watched: [], uniforms: undefined, format: undefined, light_format: undefined, flip: undefined, blank: -1, camera: -1, checker: -1, view: undefined, cast_format: undefined };
    return _state;
}

/// @ignore
function __trenchbroom_fail(_text)
{
    __trenchbroom_state().error = _text;
    return undefined;
}

/// @func trenchbroom_load(file, [options])
/// @desc Loads a level: a .map file of TrenchBroom (Standard, Valve 220, Quake 2 and Quake 3 faces, patches) or a compact file from
///       trenchbroom_save. Nothing is drawn or created yet: see trenchbroom_draw and trenchbroom_spawn.
/// @param {String} file an included file, or a file of the save area
/// @param {Struct} [options] scale (1), textures ("textures", the folder of the pictures), texture_size (64, of missing pictures), material
///        (a function: texture name -> struct or undefined), hide_faces (true), light (true), light_size (16), light_max (2048),
///        patch_steps (0: by itself), fgd (a file that says which values are numbers), omitted (false: layers "omitted from export" stay out)
/// @returns {Struct.TrenchBroomLevel} undefined when it failed: trenchbroom_last_error()
function trenchbroom_load(_file, _options = undefined)
{
    if (!is_string(_file) || _file == "") return __trenchbroom_fail("the file name is empty");
    if (!file_exists(_file)) return __trenchbroom_fail("there is no file " + _file);
    var _buffer = -1;
    try { _buffer = buffer_load(_file); } catch (_e) { _buffer = -1; }
    if (_buffer < 0) return __trenchbroom_fail("can't read " + _file);
    var _level = trenchbroom_load_buffer(_buffer, _options);
    buffer_delete(_buffer);
    if (_level != undefined) _level.file = _file;
    return _level;
}

/// @func trenchbroom_load_buffer(buffer, [options])
/// @desc The same from a buffer that holds the whole file. The buffer stays yours.
/// @param {Id.Buffer} buffer
/// @param {Struct} [options]
/// @returns {Struct.TrenchBroomLevel}
function trenchbroom_load_buffer(_buffer, _options = undefined)
{
    if (!buffer_exists(_buffer)) return __trenchbroom_fail("the buffer doesn't exist");
    var _size = buffer_get_size(_buffer);
    if (_size >= 12 && real(buffer_peek(_buffer, 0, buffer_u32)) == __TRENCHBROOM_MAGIC) return __trenchbroom_compact_read(_buffer, _options);
    if (_size < 2) return __trenchbroom_fail("the file is empty");
    // a copy with an end, so that the text can't run on
    var _copy = buffer_create(_size + 1, buffer_fixed, 1), _from = 0;
    buffer_copy(_buffer, 0, _size, _copy, 0);
    buffer_poke(_copy, _size, buffer_u8, 0);
    if (_size >= 3 && buffer_peek(_copy, 0, buffer_u8) == 0xEF && buffer_peek(_copy, 1, buffer_u8) == 0xBB) _from = 3;
    buffer_seek(_copy, buffer_seek_start, _from);
    var _text = buffer_read(_copy, buffer_string);
    buffer_delete(_copy);
    return trenchbroom_load_string(_text, _options);
}

/// @func trenchbroom_load_string(text, [options])
/// @desc The same from the text of a .map file.
/// @param {String} text
/// @param {Struct} [options]
/// @returns {Struct.TrenchBroomLevel}
function trenchbroom_load_string(_text, _options = undefined)
{
    if (!is_string(_text)) return __trenchbroom_fail("that isn't a text");
    var _level = new TrenchBroomLevel(_options), _t = get_timer();
    if (!(_level.scale > 0)) { _level.__free(); return __trenchbroom_fail("scale must be more than 0"); }
    var _raw = __trenchbroom_parse(_level, _text);
    _level.timing.read = (get_timer() - _t) / 1000;
    if (_raw == undefined) { _level.__free(); return undefined; }
    __trenchbroom_build(_level, _raw);
    _level.timing.all = (get_timer() - _t) / 1000;
    return _level;
}

/// @func trenchbroom_free(level)
/// @desc Frees the meshes, pictures and light of a level. Its instances stay: see trenchbroom_despawn.
/// @param {Struct.TrenchBroomLevel} level
function trenchbroom_free(_level)
{
    if (!is_instanceof(_level, TrenchBroomLevel)) return;
    trenchbroom_unwatch(_level);
    _level.__free();
}

/// @func TrenchBroomLevel([options])
/// @desc A level. Made by trenchbroom_load. Read its fields, don't write them.
/// @param {Struct} [options]
function TrenchBroomLevel(_options = undefined) constructor
{
    options = _options ?? {};
    file = "";
    scale = options[$ "scale"] ?? 1;
    valid = true;
    warnings = [];              // texts about what was left out or looks wrong
    entities = [];              // TrenchBroomEntity; the first is the world
    brushes = [];               // all shapes
    textures = [];              // { name, width, height, sprite, flags, alpha, ... }
    groups = [];                // layers and groups: { id, name, is_layer, parent, omitted }
    patches = [];
    map_format = "";            // "Standard" or "Valve"
    x1 = 0; y1 = 0; z1 = 0; x2 = 0; y2 = 0; z2 = 0;     // the box around everything
    timing = { read: 0, shapes: 0, hidden: 0, meshes: 0, light: 0, all: 0 };    // milliseconds
    stats = { brushes: 0, faces: 0, shown: 0, hidden: 0, triangles: 0 };
    lights = undefined;
    // light
    light_size = 0;             // pixels of the light picture's side, 0: none
    light_unit = 0;             // game units of one of its pixels
    light_sprite = -1;
    light_surface = -1;
    light_ready = false;
    __bake_buffer = -1;         // triangles for baking, freed with the level
    __casters_buffer = -1;
    __light_data = -1;          // a baked picture from a compact file
    __data = -1;                // the insides of a compact file: its triangles stay there
    __grid = undefined;
    __stamp = 0;
    __fog = undefined;
    __watch = undefined;
    __classes = undefined;
    __spawned = [];
    __spawn = undefined;

    /// @ignore
    static __warn = function(_text)
    {
        if (array_length(warnings) < 100) array_push(warnings, _text);
        else if (array_length(warnings) == 100) array_push(warnings, "... and more");
    };

    /// @ignore
    static __free = function()
    {
        if (!valid) return;
        valid = false;
        for (var _i = 0; _i < array_length(entities); _i++)
        {
            var _m = entities[_i].meshes;
            for (var _k = 0; _k < array_length(_m); _k++)
            {
                if (_m[_k].vertices != -1) vertex_delete_buffer(_m[_k].vertices);
                if (_m[_k].buffer != -1 && _m[_k].buffer != __data) buffer_delete(_m[_k].buffer);
            }
            entities[_i].meshes = [];
        }
        for (var _i = 0; _i < array_length(textures); _i++)
            if (textures[_i].own && sprite_exists(textures[_i].sprite)) { sprite_delete(textures[_i].sprite); textures[_i].sprite = -1; }
        __light_free();
        if (__bake_buffer != -1) buffer_delete(__bake_buffer);
        if (__casters_buffer != -1) buffer_delete(__casters_buffer);
        if (__light_data != -1) buffer_delete(__light_data);
        __bake_buffer = -1;
        __casters_buffer = -1;
        __light_data = -1;
        if (__data != -1) buffer_delete(__data);
        __data = -1;
    };

    /// @ignore
    static __light_free = function()
    {
        if (light_sprite != -1 && sprite_exists(light_sprite)) sprite_delete(light_sprite);
        if (light_surface != -1 && surface_exists(light_surface)) surface_free(light_surface);
        light_sprite = -1;
        light_surface = -1;
        light_ready = false;
    };

    static toString = function() { return $"TrenchBroomLevel({array_length(entities)} entities, {array_length(brushes)} brushes)"; };
}

/// @func TrenchBroomEntity(level, index)
/// @desc A thing of a level: a point such as a lamp, or something with brushes such as a door. Read its values with trenchbroom_get.
/// @param {Struct.TrenchBroomLevel} level
/// @param {Real} index
function TrenchBroomEntity(_level, _index) constructor
{
    level = _level;
    index = _index;             // its place in level.entities
    classname = "";
    names = [];                 // the properties as the editor wrote them, as texts. Two lists, because some names can't be fields in a browser
    values = [];
    x = 0;                      // its "origin"; for brushes without one, the middle of the box around them
    y = 0;
    z = 0;
    angle = 0;                  // direction, as GameMaker's
    pitch = 0;                  // degrees up
    roll = 0;
    brushes = [];               // places in level.brushes
    meshes = [];                // { texture, vertices, buffer, offset, count, double_sided }
    x1 = 0; y1 = 0; z1 = 0; x2 = 0; y2 = 0; z2 = 0;     // the box around its brushes, before it is moved
    layer_name = "";
    group_name = "";
    instance = noone;
    solid = true;               // walls and rays stop at it. false: a trigger
    shown = true;
    move_x = 0;                 // how far it was moved from where the editor has it: trenchbroom_entity_move
    move_y = 0;
    move_z = 0;
    turn = 0;                   // degrees around z, around (x, y)
    static toString = function() { return $"TrenchBroomEntity({index}, {classname})"; };
}

/// @func trenchbroom_get(entity, name, [default])
/// @desc A property of an entity as the editor wrote it: a text.
/// @param {Struct.TrenchBroomEntity} entity
/// @param {String} name
/// @param {Any} [default] when the entity doesn't have it. Default: undefined
/// @returns {String}
function trenchbroom_get(_entity, _name, _default = undefined)
{
    var _i = array_get_index(_entity.names, _name);
    return _i < 0 ? _default : _entity.values[_i];
}

/// @func trenchbroom_get_real(entity, name, [default])
/// @desc A property as a number.
/// @param {Struct.TrenchBroomEntity} entity
/// @param {String} name
/// @param {Real} [default] when it isn't there or isn't a number
/// @returns {Real}
function trenchbroom_get_real(_entity, _name, _default = 0)
{
    var _i = array_get_index(_entity.names, _name);
    return _i < 0 ? _default : __trenchbroom_number(_entity.values[_i], _default);
}

/// @func trenchbroom_get_numbers(entity, name, [default])
/// @desc A property with several numbers, such as "64 0 128": an array.
/// @param {Struct.TrenchBroomEntity} entity
/// @param {String} name
/// @param {Array<Real>} [default] when it isn't there or holds something else
/// @returns {Array<Real>}
function trenchbroom_get_numbers(_entity, _name, _default = undefined)
{
    var _i = array_get_index(_entity.names, _name);
    if (_i < 0) return _default;
    var _w = string_split(_entity.values[_i], " ", true), _out = [];
    for (var _k = 0; _k < array_length(_w); _k++)
    {
        var _v = __trenchbroom_number(_w[_k], undefined);
        if (_v == undefined) return _default;
        array_push(_out, _v);
    }
    return array_length(_out) == 0 ? _default : _out;
}

/// @func trenchbroom_get_color(entity, name, [default])
/// @desc A property with a colour, "255 128 0" or "1 0.5 0", as a colour of GameMaker.
/// @param {Struct.TrenchBroomEntity} entity
/// @param {String} name
/// @param {Constant.Color} [default]
/// @returns {Constant.Color}
function trenchbroom_get_color(_entity, _name, _default = c_white)
{
    var _c = trenchbroom_get_numbers(_entity, _name);
    if (_c == undefined || array_length(_c) < 3) return _default;
    var _by = max(_c[0], _c[1], _c[2]) > 1 ? 1 : 255;
    return make_color_rgb(clamp(round(_c[0] * _by), 0, 255), clamp(round(_c[1] * _by), 0, 255), clamp(round(_c[2] * _by), 0, 255));
}

/// @ignore A number, or _default when the text isn't one
function __trenchbroom_number(_text, _default)
{
    _text = string_trim(_text);
    var _n = string_length(_text), _digits = 0, _dots = 0;
    if (_n == 0 || _n > 40) return _default;
    for (var _i = 1; _i <= _n; _i++)
    {
        var _c = ord(string_char_at(_text, _i));
        if (_c >= 48 && _c <= 57) _digits++;
        else if (_c == 46) { _dots++; if (_dots > 1) return _default; }
        else if (_c == 45 || _c == 43) { if (_i > 1 && string_lower(string_char_at(_text, _i - 1)) != "e") return _default; }
        else if ((_c == 101 || _c == 69) && _digits > 0 && _i < _n) continue;
        else return _default;
    }
    if (_digits == 0) return _default;
    try { return real(_text); } catch (_e) { return _default; }
}

/// @func trenchbroom_entities(level, [classname])
/// @desc The entities of a class, or all but the world.
/// @param {Struct.TrenchBroomLevel} level
/// @param {String} [classname] a name, or its beginning and a star: "light*"
/// @returns {Array<Struct.TrenchBroomEntity>}
function trenchbroom_entities(_level, _classname = "*")
{
    var _out = [], _star = string_char_at(_classname, string_length(_classname)) == "*", _begin = _star ? string_copy(_classname, 1, string_length(_classname) - 1) : _classname;
    for (var _i = 1; _i < array_length(_level.entities); _i++)
    {
        var _e = _level.entities[_i];
        if (_begin == "" || (_star ? string_pos(_begin, _e.classname) == 1 : _e.classname == _begin)) array_push(_out, _e);
    }
    return _out;
}

/// @func trenchbroom_find(level, targetname)
/// @desc The entities with this "targetname".
/// @param {Struct.TrenchBroomLevel} level
/// @param {String} targetname
/// @returns {Array<Struct.TrenchBroomEntity>}
function trenchbroom_find(_level, _targetname)
{
    var _out = [];
    if (!is_string(_targetname) || _targetname == "") return _out;
    for (var _i = 1; _i < array_length(_level.entities); _i++)
        if (trenchbroom_get(_level.entities[_i], "targetname") == _targetname) array_push(_out, _level.entities[_i]);
    return _out;
}

/// @func trenchbroom_targets(entity, [name])
/// @desc The instances an entity points at: those whose "targetname" is what its "target" says. The editor draws this as an arrow.
/// @param {Struct.TrenchBroomEntity} entity
/// @param {String} [name] default "target"
/// @returns {Array<Id.Instance>}
function trenchbroom_targets(_entity, _name = "target")
{
    var _found = trenchbroom_find(_entity.level, trenchbroom_get(_entity, _name, "")), _out = [];
    for (var _i = 0; _i < array_length(_found); _i++) if (_found[_i].instance != noone && instance_exists(_found[_i].instance)) array_push(_out, _found[_i].instance);
    return _out;
}

/// @func trenchbroom_spawn(level, [depth], [classes])
/// @desc Makes an instance for each entity whose class is an object of the game. Before its Create event it gets all its properties as
///       variables, and also z, direction, image_angle (of points), tb_entity and tb_level. When all are there, variables such as
///       target hold the instance they point at (noone: there is none), and the method trenchbroom_ready is called where it exists.
/// @param {Struct.TrenchBroomLevel} level
/// @param {Real} [depth] default 0
/// @param {Struct} [classes] other objects for some classes: { monster_frog: obj_frog }. -1: none
/// @returns {Array<Id.Instance>}
function trenchbroom_spawn(_level, _depth = 0, _classes = undefined)
{
    _level.__spawn = { depth_at: _depth, classes: _classes };
    var _made = [];
    for (var _i = 1; _i < array_length(_level.entities); _i++)
    {
        var _inst = __trenchbroom_spawn_one(_level, _level.entities[_i]);
        if (_inst != noone) array_push(_made, _inst);
    }
    __trenchbroom_link(_level, _made);
    return _made;
}

/// @func trenchbroom_despawn(level)
/// @desc Destroys the instances that trenchbroom_spawn made for this level.
/// @param {Struct.TrenchBroomLevel} level
function trenchbroom_despawn(_level)
{
    for (var _i = 0; _i < array_length(_level.entities); _i++)
    {
        var _e = _level.entities[_i];
        if (_e.instance != noone && instance_exists(_e.instance)) instance_destroy(_e.instance);
        _e.instance = noone;
    }
}

/// @ignore The object for a class, or -1
function __trenchbroom_object(_level, _classname)
{
    var _o = -1, _classes = _level.__spawn.classes;
    if (_classname == "") return -1;
    if (_classes != undefined && variable_struct_exists(_classes, _classname)) _o = variable_struct_get(_classes, _classname);
    else if (asset_get_type(_classname) == asset_object) _o = asset_get_index(_classname);
    return (_o != -1 && object_exists(_o)) ? _o : -1;
}

/// @ignore Is this property one that points at another entity?
function __trenchbroom_is_link(_types, _name)
{
    var _t = _types == undefined ? undefined : _types[? _name];
    if (_t != undefined) return _t == "target_destination";
    return string_pos("target", _name) == 1 && _name != "targetname" || string_pos("killtarget", _name) == 1;
}

/// @ignore
function __trenchbroom_spawn_one(_level, _e)
{
    var _object = __trenchbroom_object(_level, _e.classname);
    if (_object == -1) return noone;
    var _vars = { tb_entity: _e, tb_level: _level, z: _e.z, direction: _e.angle }, _types = _level.__classes == undefined ? undefined : _level.__classes[$ _e.classname];
    if (array_length(_e.brushes) == 0) _vars.image_angle = _e.angle;
    var _map = undefined;
    if (_types != undefined) { _map = ds_map_create(); for (var _i = 0; _i < array_length(_types); _i++) _map[? _types[_i][0]] = _types[_i][1]; }
    for (var _i = 0; _i < array_length(_e.names); _i++)
    {
        var _name = _e.names[_i];
        if (_name == "classname" || _name == "origin" || _name == "angle" || _name == "angles" || _name == "mangle" || string_pos("_tb_", _name) == 1 || !__trenchbroom_is_name(_name)) continue;
        var _link = __trenchbroom_is_link(_map, _name);
        _vars[$ _name] = _link ? noone : __trenchbroom_value(_e, _i, _map == undefined ? undefined : _map[? _name]);
    }
    if (_map != undefined) ds_map_destroy(_map);
    var _inst = instance_create_depth(_e.x, _e.y, _level.__spawn.depth_at, _object, _vars);
    _e.instance = instance_exists(_inst) ? _inst : noone;
    return _e.instance;
}

/// @ignore Can this text be the name of a variable?
function __trenchbroom_is_name(_name)
{
    var _n = string_length(_name);
    if (_n == 0 || _n > 64) return false;
    if (string_letters(string_char_at(_name, 1)) == "" && string_char_at(_name, 1) != "_") return false;
    return string_length(string_lettersdigits(_name)) + string_count("_", _name) == _n;
}

/// @ignore The value for a variable: what the .fgd file says it is; without one, a number when it looks like one
function __trenchbroom_value(_e, _i, _type)
{
    var _text = _e.values[_i];
    switch (_type)
    {
        case undefined:
            var _v = __trenchbroom_number(_text, undefined);
            return _v == undefined ? _text : _v;
        case "integer": case "float": case "flags": return __trenchbroom_number(_text, 0);
        case "boolean": return __trenchbroom_number(_text, 0) != 0;
        case "color1": case "color255": return trenchbroom_get_color(_e, _e.names[_i]);
        case "gamemaker_asset": return asset_get_index(_text);
        case "choices":
            var _c = __trenchbroom_number(_text, undefined);
            return _c == undefined ? _text : _c;
    }
    return _text;
}

/// @ignore Sets the variables that point at other instances, then tells the new ones that all is there
function __trenchbroom_link(_level, _made)
{
    for (var _i = 0; _i < array_length(_level.entities); _i++)
    {
        var _e = _level.entities[_i];
        if (_e.instance == noone || !instance_exists(_e.instance)) continue;
        var _types = _level.__classes == undefined ? undefined : _level.__classes[$ _e.classname], _map = undefined;
        if (_types != undefined) { _map = ds_map_create(); for (var _k = 0; _k < array_length(_types); _k++) _map[? _types[_k][0]] = _types[_k][1]; }
        for (var _k = 0; _k < array_length(_e.names); _k++)
        {
            var _name = _e.names[_k];
            if (!__trenchbroom_is_link(_map, _name) || !__trenchbroom_is_name(_name)) continue;
            var _to = trenchbroom_targets(_e, _name);
            variable_instance_set(_e.instance, _name, array_length(_to) > 0 ? _to[0] : noone);
        }
        if (_map != undefined) ds_map_destroy(_map);
    }
    for (var _i = 0; _i < array_length(_made); _i++)
    {
        if (!instance_exists(_made[_i]) || !variable_instance_exists(_made[_i], "trenchbroom_ready")) continue;
        var _f = variable_instance_get(_made[_i], "trenchbroom_ready");
        if (is_method(_f)) _f();
    }
}

/// @func trenchbroom_entity_move(entity, x, y, z, [turn])
/// @desc Moves the brushes of an entity (a door, a lift): how far from where the editor has them, and degrees around z. Drawing, rays
///       and walkers follow at once; who stands on it is carried along.
/// @param {Struct.TrenchBroomEntity} entity
/// @param {Real} x
/// @param {Real} y
/// @param {Real} z
/// @param {Real} [turn] counterclockwise as GameMaker's directions, around the entity's x and y
function trenchbroom_entity_move(_entity, _x, _y, _z, _turn = 0)
{
    _entity.move_x = _x;
    _entity.move_y = _y;
    _entity.move_z = _z;
    _entity.turn = _turn;
}

/// @func trenchbroom_watch(level, [callback], [file])
/// @desc Loads the level again whenever its file is saved, on computers: build while you play. Call trenchbroom_update every step.
///       The level struct stays the same. Instances of entities that changed are made again, all others stay as they are.
///       The editor saves into your project, so watch that file: filename_path(GM_project_filename) + "datafiles/level.map". This
///       needs "Disable file system sandbox" in the Game Options of your platform. Leave watching out of the finished game.
/// @param {Struct.TrenchBroomLevel} level
/// @param {Function} [callback] called with (level, ok) after each try
/// @param {String} [file] default: the file it was loaded from
/// @returns {Bool}
function trenchbroom_watch(_level, _callback = undefined, _file = undefined)
{
    _file = _file ?? _level.file;
    if (_file == "" || !file_exists(_file)) { __trenchbroom_fail("there is no file " + string(_file) + " to watch"); return false; }
    if (os_browser != browser_not_a_browser) { __trenchbroom_fail("a browser can't watch files"); return false; }
    _level.__watch = { file: _file, sum: md5_file(_file), next: current_time + 400, callback: _callback, seen: "" };
    var _w = __trenchbroom_state().watched;
    if (!array_contains(_w, _level)) array_push(_w, _level);
    return true;
}

/// @func trenchbroom_unwatch(level)
/// @desc Stops watching the file.
/// @param {Struct.TrenchBroomLevel} level
function trenchbroom_unwatch(_level)
{
    var _w = __trenchbroom_state().watched, _i = array_get_index(_w, _level);
    if (_i >= 0) array_delete(_w, _i, 1);
    _level.__watch = undefined;
}

/// @func trenchbroom_update()
/// @desc Looks whether a watched file was saved. Call it once in a step.
function trenchbroom_update()
{
    var _w = __trenchbroom_state().watched;
    for (var _i = array_length(_w) - 1; _i >= 0; _i--)
    {
        var _level = _w[_i], _at = _level.__watch;
        if (_at == undefined || current_time < _at.next) continue;
        _at.next = current_time + 400;
        if (!file_exists(_at.file)) continue;
        var _sum = "";
        try { _sum = md5_file(_at.file); } catch (_e) { continue; }     // the editor is writing it right now
        if (_sum == _at.sum) { _at.seen = ""; continue; }
        // only when it stayed the same for one look: a file that is still growing is left alone
        if (_sum != _at.seen) { _at.seen = _sum; _at.next = current_time + 100; continue; }
        _at.sum = _sum;
        _at.seen = "";
        var _ok = trenchbroom_reload(_level, _at.file);
        if (_at.callback != undefined) _at.callback(_level, _ok);
    }
}

/// @func trenchbroom_reload(level, [file])
/// @desc Loads the file of a level again into the same struct. When it can't be read, the level stays as it was and the answer is false.
/// @param {Struct.TrenchBroomLevel} level
/// @param {String} [file] default: the file it was loaded from
/// @returns {Bool}
function trenchbroom_reload(_level, _file = undefined)
{
    var _new = trenchbroom_load(_file ?? _level.file, _level.options);
    if (_new == undefined) return false;
    var _keep = ["options", "file", "__watch", "__spawn", "__fog"];
    // the instances: entities that say the same as before keep theirs
    var _old = _level.entities, _known = ds_map_create(), _free = [];
    if (_level.__spawn != undefined)
    {
        for (var _i = 1; _i < array_length(_old); _i++)
        {
            if (_old[_i].instance == noone) continue;
            var _key = __trenchbroom_print(_level, _old[_i]);
            if (_known[? _key] == undefined) _known[? _key] = [];
            array_push(_known[? _key], _old[_i]);
        }
        for (var _i = 1; _i < array_length(_new.entities); _i++)
        {
            var _e = _new.entities[_i], _list = _known[? __trenchbroom_print(_new, _e)];
            if (_list == undefined || array_length(_list) == 0) continue;
            var _was = array_shift(_list);
            _e.instance = _was.instance;
            _e.solid = _was.solid;
            _e.shown = _was.shown;
            trenchbroom_entity_move(_e, _was.move_x, _was.move_y, _was.move_z, _was.turn);
            _was.instance = noone;
            if (instance_exists(_e.instance)) variable_instance_set(_e.instance, "tb_entity", _e);
        }
        for (var _i = 1; _i < array_length(_old); _i++)
            if (_old[_i].instance != noone && instance_exists(_old[_i].instance)) array_push(_free, _old[_i].instance);
    }
    ds_map_destroy(_known);
    // the new insides in the old struct
    _level.__free();
    var _names = struct_get_names(_new);
    for (var _i = 0; _i < array_length(_names); _i++)
    {
        var _n = _names[_i];
        if (!array_contains(_keep, _n) && !is_method(_new[$ _n])) _level[$ _n] = _new[$ _n];
    }
    for (var _i = 0; _i < array_length(_level.entities); _i++) _level.entities[_i].level = _level;
    _new.valid = false;
    if (_level.__spawn != undefined)
    {
        for (var _i = 0; _i < array_length(_free); _i++) instance_destroy(_free[_i]);
        var _made = [];
        for (var _i = 1; _i < array_length(_level.entities); _i++)
        {
            if (_level.entities[_i].instance != noone && instance_exists(_level.entities[_i].instance)) continue;
            var _inst = __trenchbroom_spawn_one(_level, _level.entities[_i]);
            if (_inst != noone) array_push(_made, _inst);
        }
        __trenchbroom_link(_level, _made);
    }
    return true;
}

/// @ignore A text that is the same for two entities with the same properties and box
function __trenchbroom_print(_level, _e)
{
    var _s = _e.classname;
    for (var _i = 0; _i < array_length(_e.names); _i++) if (_e.names[_i] != "_tb_group" && _e.names[_i] != "_tb_layer") _s += "|" + _e.names[_i] + "=" + _e.values[_i];
    if (array_length(_e.brushes) > 0) _s += $"|{array_length(_e.brushes)} {_e.x1} {_e.y1} {_e.z1} {_e.x2} {_e.y2} {_e.z2}";
    return _s;
}

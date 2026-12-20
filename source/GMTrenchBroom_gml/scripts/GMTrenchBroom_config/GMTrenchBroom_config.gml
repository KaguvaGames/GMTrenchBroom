// GMTrenchBroom: teaches the editor your game. Writes the game configuration and the entity list (.fgd) that TrenchBroom reads, from the
// objects of your project or from a list of your own. For computers, while you make the game: players never need it.

/// @func trenchbroom_config_folder()
/// @desc The folder where TrenchBroom of this user looks for games, with a slash at the end. "" where there is none.
/// @returns {String}
function trenchbroom_config_folder()
{
    if (os_browser != browser_not_a_browser) return "";
    var _home = string_replace_all(environment_get_variable("HOME"), "\\", "/");
    switch (os_type)
    {
        case os_windows:
            var _data = string_replace_all(environment_get_variable("APPDATA"), "\\", "/");
            return _data == "" ? "" : _data + "/TrenchBroom/games/";
        case os_macosx: return _home == "" ? "" : _home + "/Library/Application Support/TrenchBroom/games/";
        case os_linux: return _home == "" ? "" : _home + "/.TrenchBroom/games/";
    }
    return "";
}

/// @func trenchbroom_config_project(project, [folder], [options])
/// @desc Reads the objects of a GameMaker project and writes the configuration: each object becomes an entity with its Variable Definitions as
///       properties. Objects with the asset tag "TrenchBroom" become points, those with "TrenchBroom Brush" things with a shape (doors, lifts,
///       triggers). Without any such tag all objects become points. Needs "Disable file system sandbox" in the Game Options of your platform.
/// @param {String} project the .yyp file. When you start the game from GameMaker it is GM_project_filename
/// @param {String} [folder] where to write. Default: TrenchBroom's own folder for this user, and a folder in it with the project's name
/// @param {Struct} [options] name (shown in the editor), classes (more entities, or other looks for objects: see trenchbroom_config),
///        textures ("textures"), bounds (4096, how far the editor's 2D views go)
/// @returns {Array<Struct>} the list of entities it wrote, undefined when it failed
function trenchbroom_config_project(_project, _folder = undefined, _options = undefined)
{
    if (!is_string(_project) || _project == "" || !file_exists(_project)) return __trenchbroom_fail($"can't read the project \"{_project}\". Is the file system sandbox disabled?");
    var _root = filename_path(_project), _yyp = __trenchbroom_yy(_project);
    if (_yyp == undefined) return __trenchbroom_fail("can't understand the project file");
    var _all = {}, _order = [], _tagged = false, _o = _options ?? {}, _list = _yyp[$ "resources"] ?? [];
    for (var _i = 0; _i < array_length(_list); _i++)
    {
        var _path = _list[_i][$ "id"][$ "path"];
        if (string_pos("objects/", _path) != 1) continue;
        var _yy = __trenchbroom_yy(_root + _path);
        if (_yy == undefined) continue;
        var _tags = _yy[$ "tags"] ?? [], _kind = "";
        for (var _k = 0; _k < array_length(_tags); _k++)
        {
            var _t = string_lower(_tags[_k]);
            if (_t == "trenchbroom") _kind = "point";
            else if (_t == "trenchbroom brush") _kind = "brush";
        }
        if (_kind != "") _tagged = true;
        var _name = _yy[$ "name"], _up = _yy[$ "parentObjectId"];
        _all[$ _name] = { id: _name, kind: _kind, up: is_struct(_up) ? _up[$ "name"] : "", own: _yy[$ "properties"] ?? [], other: _yy[$ "overriddenProperties"] ?? [] };
        array_push(_order, _name);
    }
    array_sort(_order, true);
    var _classes = [];
    for (var _i = 0; _i < array_length(_order); _i++)
    {
        var _it = _all[$ _order[_i]];
        if (_tagged && _it.kind == "") continue;
        // its own variables and those of its parents; a child may have another value
        var _chain = [], _at = _it, _properties = [], _values = ds_map_create();
        for (var _k = 0; _k < 32 && _at != undefined; _k++) { array_insert(_chain, 0, _at); _at = _at.up == "" ? undefined : _all[$ _at.up]; }
        for (var _k = 0; _k < array_length(_chain); _k++)
        {
            var _own = _chain[_k].own, _other = _chain[_k].other;
            for (var _j = 0; _j < array_length(_other); _j++)
            {
                var _id = _other[_j][$ "propertyId"];
                if (is_struct(_id)) _values[? _id[$ "name"]] = string(_other[_j][$ "value"]);
            }
            for (var _j = 0; _j < array_length(_own); _j++)
            {
                var _p = __trenchbroom_definition(_own[_j]);
                if (_p != undefined) array_push(_properties, _p);
            }
        }
        for (var _k = 0; _k < array_length(_properties); _k++)
            if (_values[? _properties[_k].name] != undefined) _properties[_k].value = __trenchbroom_definition_value(_properties[_k].kind, _values[? _properties[_k].name]);
        ds_map_destroy(_values);
        array_push(_classes, { name: _it.id, type: _it.kind == "brush" ? "brush" : "point", description: "", properties: _properties });
    }
    // what the caller says about them
    var _more = _o[$ "classes"] ?? [];
    for (var _i = 0; _i < array_length(_more); _i++)
    {
        var _found = undefined;
        for (var _k = 0; _k < array_length(_classes) && _found == undefined; _k++) if (_classes[_k].name == _more[_i].name) _found = _classes[_k];
        if (_found == undefined) { array_push(_classes, _more[_i]); continue; }
        var _names = struct_get_names(_more[_i]);
        for (var _k = 0; _k < array_length(_names); _k++) _found[$ _names[_k]] = _more[_i][$ _names[_k]];
    }
    var _name = _o[$ "name"] ?? filename_change_ext(filename_name(_project), "");
    if (_folder == undefined)
    {
        _folder = trenchbroom_config_folder();
        if (_folder == "") return __trenchbroom_fail("TrenchBroom has no folder on this system: say where to write");
        _folder += _name;
    }
    return trenchbroom_config(_folder, _name, _classes, _o) ? _classes : undefined;
}

/// @ignore Reads a .yy file: JSON with commas before closing brackets
function __trenchbroom_yy(_file)
{
    if (!file_exists(_file)) return undefined;
    var _b = -1, _out = undefined;
    try { _b = buffer_load(_file); } catch (_e) { return undefined; }
    if (_b < 0) return undefined;
    // the commas go: each that is followed by a closing bracket becomes a space. Words in quotes stay as they are
    var _n = buffer_get_size(_b), _comma = -1, _quote = false;
    for (var _i = 0; _i < _n; _i++)
    {
        var _c = buffer_peek(_b, _i, buffer_u8);
        if (_quote) { if (_c == 92) _i++; else if (_c == 34) _quote = false; continue; }
        if (_c <= 32) continue;
        if (_c == 34) _quote = true;
        if ((_c == 93 || _c == 125) && _comma >= 0) buffer_poke(_b, _comma, buffer_u8, 32);
        _comma = _c == 44 ? _i : -1;
    }
    buffer_seek(_b, buffer_seek_start, 0);
    try { _out = json_parse(buffer_read(_b, buffer_text)); } catch (_e) { _out = undefined; }
    buffer_delete(_b);
    return _out;
}

/// @ignore A Variable Definition as a property of the editor. undefined when it can't be one
function __trenchbroom_definition(_d)
{
    var _name = _d[$ "name"] ?? _d[$ "%Name"], _type = "string", _help = "", _choices = [], _kind = real(_d[$ "varType"] ?? 2), _links = string_pos("target", _name) == 1;
    if (!is_string(_name) || _name == "") return undefined;
    switch (_kind)
    {
        case 0: _type = string_pos(".", string(_d[$ "value"] ?? "")) > 0 ? "float" : "integer"; break;     // the editor shows a float as 104.000000
        case 1: _type = "integer"; break;
        case 3: _type = "choices"; _choices = [["0", "No"], ["1", "Yes"]]; break;
        case 4: return undefined;                               // an expression is code: the game works it out
        case 5: _help = "(GameMaker asset)"; break;
        case 6:
            _type = "choices";
            var _items = _d[$ "listItems"] ?? [];
            for (var _i = 0; _i < array_length(_items); _i++) array_push(_choices, [__trenchbroom_definition_value(6, _items[_i]), __trenchbroom_definition_value(6, _items[_i])]);
            if (array_length(_choices) == 0 || _d[$ "multiselect"] == true) { _type = "string"; _choices = []; }
            break;
        case 7: _type = "color255"; break;
    }
    if (_links) { _type = _name == "targetname" ? "target_source" : "target_destination"; _choices = []; }
    if (_d[$ "rangeEnabled"] == true) _help = $"{_d[$ "rangeMin"]} to {_d[$ "rangeMax"]}";
    return { name: _name, type: _type, title: _help == "" ? string_replace_all(_name, "_", " ") : string_replace_all(_name, "_", " ") + " " + _help, value: _links ? "" : __trenchbroom_definition_value(_kind, string(_d[$ "value"] ?? "")), choices: _choices, kind: _kind };
}

/// @ignore
function __trenchbroom_definition_value(_kind, _value)
{
    _value = string_trim(string(_value));
    if (_kind == 3) return (string_lower(_value) == "true" || _value == "1") ? "1" : "0";
    if (_kind == 7)
    {
        // $AABBGGRR
        var _n = string_length(_value);
        if (string_char_at(_value, 1) != "$" || _n < 7) return "255 255 255";
        var _c = [0, 0, 0];
        for (var _i = 0; _i < 3; _i++)
        {
            var _two = string_lower(string_copy(_value, _n - 1 - _i * 2, 2));
            _c[_i] = max(0, string_pos(string_char_at(_two, 1), "0123456789abcdef") - 1) * 16 + max(0, string_pos(string_char_at(_two, 2), "0123456789abcdef") - 1);
        }
        return $"{_c[0]} {_c[1]} {_c[2]}";
    }
    if (string_length(_value) >= 2 && string_char_at(_value, 1) == "\"" && string_char_at(_value, string_length(_value)) == "\"") _value = string_copy(_value, 2, string_length(_value) - 2);
    if (_kind == 5 && (_value == "noone" || _value == "undefined")) return "";
    return _value;
}

/// @func trenchbroom_config(folder, name, classes, [options])
/// @desc Writes a game configuration for TrenchBroom: GameConfig.cfg, the entity list, an icon, a first map and pictures of the tool textures.
///       Then in the editor: Preferences, Games, your game, "Game Path" = the datafiles folder of your project.
/// @param {String} folder made when it isn't there. The editor finds it in trenchbroom_config_folder() + a name
/// @param {String} name shown in the editor
/// @param {Array<Struct>} classes one struct for each entity: name, type ("point" or "brush"), description, color ([0-1, 0-1, 0-1]), size
///        ([x1, y1, z1, x2, y2, z2] for points), model (a file below the game path), properties: an array of { name, type, title, value, choices }
///        where type is string, integer, float, color255, choices ([[value, text], ...]), flags ([[1, text, on], ...]), target_source or target_destination
/// @param {Struct} [options] textures ("textures"), bounds (4096)
/// @returns {Bool}
function trenchbroom_config(_folder, _name, _classes, _options = undefined)
{
    var _o = _options ?? {}, _textures = _o[$ "textures"] ?? "textures", _size = _o[$ "bounds"] ?? 4096, _file = "";
    if (!is_string(_folder) || _folder == "") { __trenchbroom_fail("the folder has no name"); return false; }
    _folder = string_replace_all(_folder, "\\", "/");
    if (string_char_at(_folder, string_length(_folder)) != "/") _folder += "/";
    _name = __trenchbroom_plain(_name);
    for (var _i = 1; _i <= string_length(_name); _i++)
    {
        var _c = string_char_at(_name, _i);
        _file += (string_lettersdigits(_c) != "" || _c == "-" || _c == "_") ? _c : "_";
    }
    if (_file == "") { __trenchbroom_fail("the game has no name"); return false; }
    if (!__trenchbroom_write_text(_folder + _file + ".fgd", trenchbroom_fgd_text(_classes))) { __trenchbroom_fail("can't write to " + _folder + ". Is the file system sandbox disabled?"); return false; }
    var _cfg = @'{
    "version": 9,
    "name": "@NAME@",
    "icon": "Icon.png",
    "fileformats": [
        { "format": "Valve", "initialmap": "initial.map" },
        { "format": "Standard" },
        { "format": "Quake3 (Valve)" }
    ],
    "filesystem": {
        "searchpath": ".",
        "packageformat": { "extension": ".zip", "format": "zip" }
    },
    "materials": {
        "root": "@TEXTURES@",
        "extensions": [ ".png" ]
    },
    "entities": {
        "definitions": [ "@FILE@.fgd" ],
        "defaultcolor": "0.6 0.6 0.6 1.0",
        "setDefaultProperties": true
    },
    "tags": {
        "brush": [
            { "name": "Trigger", "attribs": [ "transparent" ], "match": "classname", "pattern": "*trigger*", "material": "tools/trigger" }
        ],
        "brushface": [
            { "name": "Clip", "attribs": [ "transparent" ], "match": "material", "pattern": "clip" },
            { "name": "Skip", "attribs": [ "transparent" ], "match": "material", "pattern": "skip" },
            { "name": "Trigger texture", "attribs": [ "transparent" ], "match": "material", "pattern": "trigger" },
            { "name": "Water", "attribs": [ "transparent" ], "match": "material", "pattern": "water*" },
            { "name": "Glass", "attribs": [ "transparent" ], "match": "material", "pattern": "glass*" },
            { "name": "Sky", "match": "material", "pattern": "sky*" }
        ]
    },
    "softMapBounds": "-@SIZE@ -@SIZE@ -@SIZE@ @SIZE@ @SIZE@ @SIZE@"
}
';
    _cfg = string_replace_all(string_replace_all(string_replace_all(string_replace_all(_cfg, "@NAME@", _name), "@TEXTURES@", _textures), "@FILE@", _file), "@SIZE@", string(_size));
    __trenchbroom_write_text(_folder + "GameConfig.cfg", _cfg);
    // a floor to begin with, a place for the player and a lamp
    var _floor = "", _p = ["( -256 -256 -16 ) ( -256 -255 -16 ) ( -256 -256 -15 )", "( -256 -256 -16 ) ( -256 -256 -15 ) ( -255 -256 -16 )", "( -256 -256 -16 ) ( -255 -256 -16 ) ( -256 -255 -16 )",
        "( 256 256 0 ) ( 256 257 0 ) ( 257 256 0 )", "( 256 256 0 ) ( 257 256 0 ) ( 256 256 1 )", "( 256 256 0 ) ( 256 256 1 ) ( 256 257 0 )"];
    var _axes = ["[ 0 1 0 0 ] [ 0 0 -1 0 ]", "[ 1 0 0 0 ] [ 0 0 -1 0 ]", "[ 1 0 0 0 ] [ 0 -1 0 0 ]", "[ 1 0 0 0 ] [ 0 -1 0 0 ]", "[ 1 0 0 0 ] [ 0 0 -1 0 ]", "[ 0 1 0 0 ] [ 0 0 -1 0 ]"];
    for (var _i = 0; _i < 6; _i++) _floor += $"{_p[_i]} tools/floor {_axes[_i]} 0 1 1\n";
    __trenchbroom_write_text(_folder + "initial.map", $"// Game: {_name}\n// Format: Valve\n// entity 0\n\{\n\"mapversion\" \"220\"\n\"classname\" \"worldspawn\"\n// brush 0\n\{\n{_floor}\}\n\}\n// entity 1\n\{\n\"classname\" \"light\"\n\"origin\" \"0 0 128\"\n\"light\" \"300\"\n\}\n");
    __trenchbroom_tool_pictures(_folder);
    return file_exists(_folder + "GameConfig.cfg");
}

/// @func trenchbroom_tool_textures(folder)
/// @desc Writes pictures of the textures with a meaning (clip, skip, trigger, sky and a floor) into the folder "tools" of your textures, so
///       that the editor can show them.
/// @param {String} folder the folder of your textures: filename_path(GM_project_filename) + "datafiles/textures/"
/// @returns {Bool}
function trenchbroom_tool_textures(_folder)
{
    _folder = string_replace_all(_folder, "\\", "/");
    if (string_char_at(_folder, string_length(_folder)) != "/") _folder += "/";
    if (!directory_exists(_folder + "tools")) directory_create(_folder + "tools");
    var _names = ["clip", "skip", "trigger", "sky", "floor"], _colors = [ #B04A7A, #8A8A40, #C07020, #5090D0, #8C8C96], _ok = true;
    for (var _i = 0; _i < 5; _i++)
    {
        var _f = surface_create(64, 64);
        surface_set_target(_f);
        draw_clear_alpha(_colors[_i], 1);
        var _c = draw_get_color();
        draw_set_color(merge_color(_colors[_i], c_white, 0.35));
        // a letter in thick lines, so that they differ without colours too. The floor is made of squares
        var _l = [[20, 16, 44, 16, 20, 16, 20, 48, 20, 48, 44, 48], [20, 16, 44, 16, 20, 16, 20, 32, 20, 32, 44, 32, 44, 32, 44, 48, 44, 48, 20, 48], [16, 16, 48, 16, 32, 16, 32, 48], [], [0, 0, 64, 0, 0, 0, 0, 64, 32, 0, 32, 64, 0, 32, 64, 32]][_i];
        for (var _k = 0; _k < array_length(_l); _k += 4) draw_line_width(_l[_k], _l[_k + 1], _l[_k + 2], _l[_k + 3], _i == 4 ? 2 : 6);
        draw_set_color(_c);
        surface_reset_target();
        surface_save(_f, _folder + "tools/" + _names[_i] + ".png");
        surface_free(_f);
        if (!file_exists(_folder + "tools/" + _names[_i] + ".png")) _ok = false;
    }
    if (!_ok) __trenchbroom_fail("can't write pictures to " + _folder);
    return _ok;
}

/// @ignore The icon of the game in the editor
function __trenchbroom_tool_pictures(_folder)
{
    var _f = surface_create(32, 32), _c = draw_get_color();
    surface_set_target(_f);
    draw_clear_alpha(c_black, 0);
    draw_set_color(#3C8C64);
    draw_rectangle(2, 2, 29, 29, false);
    draw_set_color(c_white);
    for (var _i = 0; _i < 3; _i++) draw_rectangle(6 + _i * 7, 20 - _i * 6, 12 + _i * 7, 25, false);      // steps
    draw_set_color(_c);
    surface_reset_target();
    surface_save(_f, _folder + "Icon.png");
    surface_free(_f);
}

/// @ignore
function __trenchbroom_write_text(_file, _text)
{
    var _folder = filename_path(_file), _b = buffer_create(1024, buffer_grow, 1), _ok = true;
    if (!directory_exists(_folder)) directory_create(_folder);
    buffer_write(_b, buffer_text, _text);
    try { buffer_save_ext(_b, _file, 0, buffer_tell(_b)); } catch (_e) { _ok = false; }
    buffer_delete(_b);
    return _ok && file_exists(_file);
}

/// @ignore A text that can stand in quotes in the editor's files
function __trenchbroom_plain(_text)
{
    return string_replace_all(string_replace_all(string_replace_all(string_replace_all(string(_text), "\"", "'"), "\\", "/"), "\n", " "), "\r", "");
}

/// @func trenchbroom_fgd_text(classes)
/// @desc The text of an entity list (.fgd) for the editor: your classes, and the lamps and world values that this extension knows.
/// @param {Array<Struct>} classes see trenchbroom_config
/// @returns {String}
function trenchbroom_fgd_text(_classes)
{
    var _s = "// Entity list for TrenchBroom, written by GMTrenchBroom. Don't change it by hand: it is written again from your project.\n\n";
    _s += @'@baseclass = Entity
[
    targetname(target_source) : "Name, for others to point at"
    target(target_destination) : "Points at"
]

@baseclass = Placed
[
    angle(integer) : "Direction" : 0
]

@baseclass = Shape
[
    _shadow(choices) : "Throws a shadow (baked, for things that stand still)" : "0" = [ "0" : "No" "1" : "Yes" ]
    _solid(choices) : "Things bump into it" : "1" = [ "0" : "No" "1" : "Yes" ]
]

@SolidClass = worldspawn : "The world"
[
    message(string) : "Name of the level"
    _minlight(integer) : "Light that is everywhere, 0 to 255" : 16
    _minlight_color(color255) : "Its colour" : "255 255 255"
    _sunlight(integer) : "Light of the sun, 0 to 400" : 0
    _sunlight_color(color255) : "Its colour" : "255 255 255"
    _sun_mangle(string) : "Where the sun shines: direction, degrees up, 0" : "45 -60 0"
    _sunlight2(integer) : "Light of the sky, 0 to 400" : 0
    _sunlight2_color(color255) : "Its colour" : "255 255 255"
    _fog_color(color255) : "Colour of the fog" : "128 144 160"
    _fog_start(integer) : "Fog begins at this distance" : 0
    _fog_end(integer) : "Fog hides everything at this distance. 0: no fog" : 0
]

@baseclass color(255 240 160) size(-8 -8 -8, 8 8 8) = Lamp
[
    targetname(target_source) : "Name"
    light(integer) : "How far it shines" : 300
    _color(color255) : "Colour" : "255 255 255"
]

@PointClass base(Lamp) = light : "A lamp" []

@PointClass base(Lamp) = light_spot : "A lamp with a cone of light. It shines at its target, or where its angles say"
[
    target(target_destination) : "Shines at"
    mangle(string) : "Or: direction, degrees up, 0" : "0 -90 0"
    _cone(integer) : "Width of the cone in degrees" : 60
    _softcone(integer) : "Width of its bright middle" : 40
]

@PointClass base(Lamp) = light_sun : "A sun: the same light from one side everywhere. light 255 is full"
[
    mangle(string) : "Where it shines: direction, degrees up, 0" : "45 -60 0"
]

@PointClass color(128 128 128) size(-8 -8 -8, 8 8 8) = info_null : "A place to point at" [ targetname(target_source) : "Name" ]

@SolidClass base(Entity, Shape) = func_wall : "A shape of its own that you can move or hide" []

';
    for (var _i = 0; _i < array_length(_classes); _i++)
    {
        var _c = _classes[_i], _brush = (_c[$ "type"] ?? "point") == "brush", _color = _c[$ "color"] ?? (_brush ? [0.4, 0.8, 1] : [0.4, 1, 0.6]), _box = _c[$ "size"] ?? [-16, -16, -16, 16, 16, 16], _properties = _c[$ "properties"] ?? [], _text = __trenchbroom_plain(_c[$ "description"] ?? "");
        _s += _brush ? "@SolidClass base(Entity, Shape)" : "@PointClass base(Entity, Placed)";
        _s += $" color({round(_color[0] * 255)} {round(_color[1] * 255)} {round(_color[2] * 255)})";
        if (!_brush) _s += $" size({_box[0]} {_box[1]} {_box[2]}, {_box[3]} {_box[4]} {_box[5]})";
        if (!_brush && _c[$ "model"] != undefined) _s += $" model(\{ \"path\": \"{__trenchbroom_plain(_c.model)}\" \})";
        _s += $" = {_c.name} : \"{_text == "" ? _c.name : _text}\"\n[\n";
        for (var _k = 0; _k < array_length(_properties); _k++)
        {
            var _p = _properties[_k], _type = _p[$ "type"] ?? "string", _value = __trenchbroom_plain(_p[$ "value"] ?? ""), _list = _p[$ "choices"] ?? [];
            if (_p.name == "targetname" || _p.name == "target") continue;        // each has these
            if (_type == "flags")
            {
                _s += $"    {_p.name}(flags) =\n    [\n";
                for (var _j = 0; _j < array_length(_list); _j++) _s += $"        {_list[_j][0]} : \"{__trenchbroom_plain(_list[_j][1])}\" : {array_length(_list[_j]) > 2 && _list[_j][2] ? 1 : 0}\n";
                _s += "    ]\n";
                continue;
            }
            _s += $"    {_p.name}({_type}) : \"{__trenchbroom_plain(_p[$ "title"] ?? _p.name)}\"";
            if (_type == "integer") _s += $" : {round(__trenchbroom_number(_value, 0))}";
            else if (_type == "choices" || _value != "") _s += $" : \"{_value}\"";
            if (_type == "choices")
            {
                _s += " =\n    [\n";
                for (var _j = 0; _j < array_length(_list); _j++) _s += $"        \"{__trenchbroom_plain(_list[_j][0])}\" : \"{__trenchbroom_plain(_list[_j][1])}\"\n";
                _s += "    ]";
            }
            _s += "\n";
        }
        _s += "]\n\n";
    }
    return _s;
}

/// @func trenchbroom_fgd_read(file)
/// @desc Reads which properties the entities of an .fgd file have. The option "fgd" of trenchbroom_load uses it to give variables the right
///       kind of value: numbers, colours, assets.
/// @param {String} file
/// @returns {Struct} for each class an array of [property, type], with those of its base classes. undefined when it can't be read
function trenchbroom_fgd_read(_file)
{
    if (!is_string(_file) || !file_exists(_file)) return __trenchbroom_fail($"there is no file {_file}");
    var _b = -1;
    try { _b = buffer_load(_file); } catch (_e) { _b = -1; }
    if (_b < 0) return __trenchbroom_fail($"can't read {_file}");
    // words: a quoted text begins with a quote
    var _n = buffer_get_size(_b), _w = [], _i = 0, _text = buffer_create(_n + 1, buffer_fixed, 1);
    buffer_copy(_b, 0, _n, _text, 0);
    buffer_poke(_text, _n, buffer_u8, 0);
    buffer_delete(_b);
    while (_i < _n)
    {
        var _c = buffer_peek(_text, _i, buffer_u8);
        if (_c <= 32) { _i++; continue; }
        if (_c == 47 && buffer_peek(_text, _i + 1, buffer_u8) == 47) { while (_i < _n && buffer_peek(_text, _i, buffer_u8) != 10) _i++; continue; }
        var _from = _i;
        if (_c == 34)
        {
            _i++;
            while (_i < _n && buffer_peek(_text, _i, buffer_u8) != 34) _i++;
            buffer_poke(_text, _i, buffer_u8, 0);
            array_push(_w, buffer_peek(_text, _from, buffer_string));
            _i++;
            continue;
        }
        if (_c == 40 || _c == 41 || _c == 91 || _c == 93 || _c == 58 || _c == 61 || _c == 44 || _c == 123 || _c == 125) { array_push(_w, chr(_c)); _i++; continue; }
        while (_i < _n)
        {
            _c = buffer_peek(_text, _i, buffer_u8);
            if (_c <= 34 || _c == 40 || _c == 41 || _c == 91 || _c == 93 || _c == 58 || _c == 61 || _c == 44 || _c == 123 || _c == 125) break;
            _i++;
        }
        buffer_poke(_text, _i, buffer_u8, 0);
        array_push(_w, buffer_peek(_text, _from, buffer_string));
        buffer_poke(_text, _i, buffer_u8, _c);
    }
    buffer_delete(_text);
    var _out = {}, _count = array_length(_w);
    for (_i = 0; _i < _count; _i++)
    {
        if (string_char_at(_w[_i], 1) != "@") continue;
        // the head: base(A, B) and others, until "= name"
        var _types = [], _name = "";
        for (_i++; _i < _count && _w[_i] != "=" && _w[_i] != "["; _i++)
        {
            if (string_lower(_w[_i]) != "base" || _i + 1 >= _count || _w[_i + 1] != "(") continue;
            for (_i += 2; _i < _count && _w[_i] != ")"; _i++)
            {
                var _base = _out[$ _w[_i]];
                if (_base != undefined) for (var _k = 0; _k < array_length(_base); _k++) array_push(_types, _base[_k]);
            }
        }
        if (_i + 1 >= _count || _w[_i] != "=") continue;
        _i++;
        _name = _w[_i];
        while (_i < _count && _w[_i] != "[") _i++;
        var _deep = 1;
        for (_i++; _i < _count && _deep > 0; _i++)
        {
            if (_w[_i] == "[") _deep++;
            else if (_w[_i] == "]") _deep--;
            else if (_deep == 1 && _i + 3 < _count && _w[_i + 1] == "(" && _w[_i + 3] == ")")
            {
                var _type = string_lower(_w[_i + 2]);
                if (_type == "string" && _i + 5 < _count && _w[_i + 4] == ":" && string_pos("(GameMaker asset)", _w[_i + 5]) > 0) _type = "gamemaker_asset";
                array_push(_types, [_w[_i], _type]);
                _i += 3;
            }
        }
        _i--;
        if (_name != "") _out[$ _name] = _types;
    }
    return _out;
}

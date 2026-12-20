// GMTrenchBroom: the compact file for finished games. Shapes, triangles and light are ready in it: phones and browsers load it quickly.
//
// The file: "GMTB", format number, then for two zlib blocks their packed and unpacked sizes (u32 each), then the blocks:
// the level, and the light picture (RGBA, size 0 when there is none).

/// @func trenchbroom_save(level, file, [with_light])
/// @desc Writes the compact file. Load it with trenchbroom_load as any level. Patches, hidden faces and all collision are in it; pictures aren't.
/// @param {Struct.TrenchBroomLevel} level
/// @param {String} file
/// @param {Bool} [with_light] default true: the finished light picture goes in, so that the player's device doesn't have to work it out.
///        Then call this where drawing works, such as a Draw event. false: a smaller file, and the light is worked out after loading
/// @returns {Bool}
function trenchbroom_save(_level, _file, _with_light = true)
{
    var _b = trenchbroom_save_buffer(_level, _with_light), _ok = true;
    if (_b == undefined) return false;
    try { buffer_save(_b, _file); } catch (_e) { _ok = false; }
    buffer_delete(_b);
    if (!_ok) __trenchbroom_fail("can't write " + string(_file));
    return _ok;
}

/// @func trenchbroom_save_buffer(level, [with_light])
/// @desc The same into a new buffer, which is yours.
/// @param {Struct.TrenchBroomLevel} level
/// @param {Bool} [with_light]
/// @returns {Id.Buffer} undefined when it failed
function trenchbroom_save_buffer(_level, _with_light = true)
{
    if (!is_instanceof(_level, TrenchBroomLevel) || !_level.valid) return __trenchbroom_fail("that isn't a level");
    var _light = -1, _size = _level.light_size;
    if (_with_light && _size > 0)
    {
        if (!_level.light_ready) trenchbroom_light(_level);
        if (_level.light_sprite == -1) return __trenchbroom_fail("the light can't be worked out here: call this in a Draw event");
        var _f = surface_create(_size, _size);
        surface_set_target(_f);
        draw_clear_alpha(c_black, 1);
        gpu_push_state();
        gpu_set_blendenable(false);
        gpu_set_texfilter(false);
        draw_sprite(_level.light_sprite, 0, 0, 0);
        gpu_pop_state();
        surface_reset_target();
        _light = buffer_create(_size * _size * 4, buffer_fixed, 1);
        buffer_get_surface(_light, _f, 0);
        surface_free(_f);
    }
    var _o = buffer_create(1048576, buffer_grow, 1);
    buffer_write(_o, buffer_string, _level.map_format);
    buffer_write(_o, buffer_f64, _level.scale);
    __trenchbroom_write_box(_o, _level);
    buffer_write(_o, buffer_u32, _size);
    buffer_write(_o, buffer_f64, _level.light_unit);
    buffer_write(_o, buffer_u8, _light == -1 ? 0 : 1);
    // what the .fgd file said
    var _classes = [];
    if (_level.__classes != undefined)
    {
        var _names = struct_get_names(_level.__classes);
        for (var _i = 0; _i < array_length(_names); _i++) array_push(_classes, [_names[_i], _level.__classes[$ _names[_i]]]);
    }
    buffer_write(_o, buffer_string, json_stringify(_classes));
    buffer_write(_o, buffer_string, json_stringify(_level.warnings));
    var _l = _level.textures;
    buffer_write(_o, buffer_u32, array_length(_l));
    for (var _i = 0; _i < array_length(_l); _i++)
    {
        var _t = _l[_i];
        buffer_write(_o, buffer_string, _t.name);
        buffer_write(_o, buffer_u32, _t.width);
        buffer_write(_o, buffer_u32, _t.height);
        buffer_write(_o, buffer_u32, _t.flags);
        buffer_write(_o, buffer_f32, _t.alpha);
    }
    _l = _level.groups;
    buffer_write(_o, buffer_u32, array_length(_l));
    for (var _i = 0; _i < array_length(_l); _i++)
    {
        var _g = _l[_i];
        buffer_write(_o, buffer_string, string(_g.id));
        buffer_write(_o, buffer_string, string(_g.name));
        buffer_write(_o, buffer_string, _g.parent == undefined ? "" : string(_g.parent));
        buffer_write(_o, buffer_u8, (_g.is_layer ? 1 : 0) + (_g.omitted ? 2 : 0));
    }
    _l = _level.entities;
    buffer_write(_o, buffer_u32, array_length(_l));
    for (var _i = 0; _i < array_length(_l); _i++)
    {
        var _e = _l[_i], _n = array_length(_e.names);
        buffer_write(_o, buffer_string, _e.classname);
        buffer_write(_o, buffer_string, _e.layer_name);
        buffer_write(_o, buffer_string, _e.group_name);
        buffer_write(_o, buffer_u32, _n);
        for (var _k = 0; _k < _n; _k++)
        {
            buffer_write(_o, buffer_string, _e.names[_k]);
            buffer_write(_o, buffer_string, _e.values[_k]);
        }
        buffer_write(_o, buffer_f64, _e.x);
        buffer_write(_o, buffer_f64, _e.y);
        buffer_write(_o, buffer_f64, _e.z);
        buffer_write(_o, buffer_f64, _e.angle);
        buffer_write(_o, buffer_f64, _e.pitch);
        buffer_write(_o, buffer_f64, _e.roll);
        __trenchbroom_write_box(_o, _e);
        buffer_write(_o, buffer_u8, _e.solid ? 1 : 0);
        _n = array_length(_e.brushes);
        buffer_write(_o, buffer_u32, _n);
        for (var _k = 0; _k < _n; _k++) buffer_write(_o, buffer_u32, _e.brushes[_k]);
    }
    // layers and groups of brushes: each name once
    var _words = [], _seen = ds_map_create();
    _l = _level.brushes;
    for (var _i = 0; _i < array_length(_l); _i++)
    {
        if (_seen[? _l[_i].layer_name] == undefined) { _seen[? _l[_i].layer_name] = array_length(_words); array_push(_words, _l[_i].layer_name); }
        if (_seen[? _l[_i].group_name] == undefined) { _seen[? _l[_i].group_name] = array_length(_words); array_push(_words, _l[_i].group_name); }
    }
    buffer_write(_o, buffer_u32, array_length(_words));
    for (var _i = 0; _i < array_length(_words); _i++) buffer_write(_o, buffer_string, _words[_i]);
    buffer_write(_o, buffer_u32, array_length(_l));
    for (var _i = 0; _i < array_length(_l); _i++)
    {
        var _b = _l[_i], _n = array_length(_b.faces);
        buffer_write(_o, buffer_u32, _b.entity);
        buffer_write(_o, buffer_u8, (_b.solid ? 1 : 0) + (_b.opaque ? 2 : 0) + (_b.patch ? 4 : 0));
        buffer_write(_o, buffer_u16, _seen[? _b.layer_name]);
        buffer_write(_o, buffer_u16, _seen[? _b.group_name]);
        __trenchbroom_write_box(_o, _b);
        buffer_write(_o, buffer_u16, _n);
        for (var _k = 0; _k < _n; _k++)
        {
            var _f = _b.faces[_k], _p = _f.points, _m = array_length(_p), _more = _f.contents != 0 || _f.surface != 0 || _f.value != 0;
            buffer_write(_o, buffer_u16, _f.texture);
            buffer_write(_o, buffer_u8, (_f.shown ? 1 : 0) + (_f.hidden ? 2 : 0) + (_more ? 4 : 0));
            for (var _j = 0; _j < 4; _j++) buffer_write(_o, buffer_f64, _b.planes[_k * 4 + _j]);
            if (_more)
            {
                buffer_write(_o, buffer_f64, _f.contents);
                buffer_write(_o, buffer_f64, _f.surface);
                buffer_write(_o, buffer_f64, _f.value);
            }
            buffer_write(_o, buffer_u16, _m);
            for (var _j = 0; _j < _m; _j++) buffer_write(_o, buffer_f32, _p[_j]);
        }
    }
    ds_map_destroy(_seen);
    var _s = _level.stats;
    buffer_write(_o, buffer_u32, _s.brushes);
    buffer_write(_o, buffer_u32, _s.faces);
    buffer_write(_o, buffer_u32, _s.shown);
    buffer_write(_o, buffer_u32, _s.hidden);
    buffer_write(_o, buffer_u32, _s.triangles);
    // triangles
    _l = _level.entities;
    var _count = 0;
    for (var _i = 0; _i < array_length(_l); _i++) _count += array_length(_l[_i].meshes);
    buffer_write(_o, buffer_u32, _count);
    for (var _i = 0; _i < array_length(_l); _i++) for (var _k = 0; _k < array_length(_l[_i].meshes); _k++)
    {
        var _m = _l[_i].meshes[_k];
        buffer_write(_o, buffer_u32, _i);
        buffer_write(_o, buffer_u32, _m.texture);
        buffer_write(_o, buffer_u32, _m.double_sided ? 1 : 0);
        buffer_write(_o, buffer_u32, _m.count);
        __trenchbroom_write_bytes(_o, _m.buffer, _m.offset, _m.count * __TRENCHBROOM_STRIDE);
    }
    // what is needed to work out the light later
    if (_light == -1)
    {
        var _a = _level.__bake_buffer, _c = _level.__casters_buffer;
        buffer_write(_o, buffer_u32, _a == -1 ? 0 : buffer_get_size(_a));
        if (_a != -1) __trenchbroom_write_bytes(_o, _a, 0, buffer_get_size(_a));
        buffer_write(_o, buffer_u32, _c == -1 ? 0 : buffer_get_size(_c));
        if (_c != -1) __trenchbroom_write_bytes(_o, _c, 0, buffer_get_size(_c));
    }
    buffer_write(_o, buffer_u32, __TRENCHBROOM_MAGIC);
    var _used = buffer_tell(_o), _packed = buffer_compress(_o, 0, _used), _packed_light = _light == -1 ? -1 : buffer_compress(_light, 0, buffer_get_size(_light));
    buffer_delete(_o);
    if (_light != -1) buffer_delete(_light);
    var _na = buffer_get_size(_packed), _nb = _packed_light == -1 ? 0 : buffer_get_size(_packed_light), _out = buffer_create(28 + _na + _nb, buffer_fixed, 1);
    buffer_write(_out, buffer_u32, __TRENCHBROOM_MAGIC);
    buffer_write(_out, buffer_u32, __TRENCHBROOM_FORMAT);
    buffer_write(_out, buffer_u32, _na);
    buffer_write(_out, buffer_u32, _used);
    buffer_write(_out, buffer_u32, _nb);
    buffer_write(_out, buffer_u32, _nb == 0 ? 0 : _size * _size * 4);
    buffer_copy(_packed, 0, _na, _out, 28);
    if (_nb > 0) buffer_copy(_packed_light, 0, _nb, _out, 28 + _na);
    buffer_poke(_out, 24, buffer_u32, __trenchbroom_sum(_out));
    buffer_seek(_out, buffer_seek_start, 0);
    buffer_delete(_packed);
    if (_packed_light != -1) buffer_delete(_packed_light);
    return _out;
}

/// @ignore
function __trenchbroom_write_box(_o, _b)
{
    buffer_write(_o, buffer_f64, _b.x1);
    buffer_write(_o, buffer_f64, _b.y1);
    buffer_write(_o, buffer_f64, _b.z1);
    buffer_write(_o, buffer_f64, _b.x2);
    buffer_write(_o, buffer_f64, _b.y2);
    buffer_write(_o, buffer_f64, _b.z2);
}

/// @ignore
function __trenchbroom_read_box(_r, _b)
{
    _b.x1 = buffer_read(_r, buffer_f64);
    _b.y1 = buffer_read(_r, buffer_f64);
    _b.z1 = buffer_read(_r, buffer_f64);
    _b.x2 = buffer_read(_r, buffer_f64);
    _b.y2 = buffer_read(_r, buffer_f64);
    _b.z2 = buffer_read(_r, buffer_f64);
}

/// @ignore Appends bytes that begin at a multiple of 4
function __trenchbroom_write_bytes(_o, _from, _offset, _size)
{
    while (buffer_tell(_o) mod 4 != 0) buffer_write(_o, buffer_u8, 0);
    var _at = buffer_tell(_o);
    if (_at + _size + 65536 > buffer_get_size(_o)) buffer_resize(_o, (_at + _size) * 2 + 65536);
    buffer_copy(_from, _offset, _size, _o, _at);
    buffer_seek(_o, buffer_seek_start, _at + _size);
}

/// @ignore A number that changes when anything in a compact file does. Needed because a browser unpacks damaged data without a word
function __trenchbroom_sum(_file)
{
    var _size = buffer_get_size(_file), _before = buffer_tell(_file), _a = 1, _b = 0;
    buffer_seek(_file, buffer_seek_start, 8);
    repeat (4) { _a = (_a + real(buffer_read(_file, buffer_u32))) mod 4294967291; _b = (_b + _a) mod 4294967291; }
    buffer_seek(_file, buffer_seek_start, 28);
    repeat ((_size - 28) div 4) { _a = (_a + real(buffer_read(_file, buffer_u32))) mod 4294967291; _b = (_b + _a) mod 4294967291; }
    repeat ((_size - 28) mod 4) { _a = (_a + real(buffer_read(_file, buffer_u8))) mod 4294967291; _b = (_b + _a) mod 4294967291; }
    buffer_seek(_file, buffer_seek_start, _before);
    return _b;
}

/// @ignore How many things come now. An error when there isn't room for so many: in a browser reading past the end goes on for ever
function __trenchbroom_read_many(_r, _most, _bytes = 1)
{
    var _n = real(buffer_read(_r, buffer_u32));
    if (!(_n <= _most && _n * _bytes <= buffer_get_size(_r) - buffer_tell(_r))) throw "a number that can't be right";
    return _n;
}

/// @ignore Goes on at the next multiple of 4
function __trenchbroom_align(_r)
{
    buffer_seek(_r, buffer_seek_start, ceil(buffer_tell(_r) / 4) * 4);
}

/// @ignore A u32 as a number that can be used for everything in a browser too. An error when it is larger than it can be
function __trenchbroom_read_count(_r, _most)
{
    var _n = real(buffer_read(_r, buffer_u32));
    if (!(_n <= _most)) throw "a number that can't be right";
    return _n;
}

/// @ignore One zlib block of the file in a buffer of its own, or -1
function __trenchbroom_unpack(_file, _offset, _packed, _size)
{
    if (_packed < 2 || _offset + _packed > buffer_get_size(_file) || _size < 1 || _size > 1500000000) return -1;
    var _part = buffer_create(_packed, buffer_fixed, 1), _out = -1;
    buffer_copy(_file, _offset, _packed, _part, 0);
    if (buffer_peek(_part, 0, buffer_u8) == 0x78) { try { _out = buffer_decompress(_part); } catch (_e) { _out = -1; } }
    buffer_delete(_part);
    if (is_undefined(_out) || _out < 0) return -1;
    if (buffer_get_size(_out) < _size) { buffer_delete(_out); return -1; }
    return _out;
}

/// @ignore
function __trenchbroom_compact_read(_file, _options)
{
    var _t0 = get_timer(), _size = buffer_get_size(_file), _bad = "the compact file is damaged";
    if (_size < 28) return __trenchbroom_fail(_bad);
    if (real(buffer_peek(_file, 4, buffer_u32)) != __TRENCHBROOM_FORMAT) return __trenchbroom_fail("the compact file was made by another version of GMTrenchBroom: save it again");
    var _na = real(buffer_peek(_file, 8, buffer_u32)), _ua = real(buffer_peek(_file, 12, buffer_u32)), _nb = real(buffer_peek(_file, 16, buffer_u32)), _ub = real(buffer_peek(_file, 20, buffer_u32));
    if (28 + _na + _nb != _size || __trenchbroom_sum(_file) != real(buffer_peek(_file, 24, buffer_u32))) return __trenchbroom_fail(_bad);
    var _r = __trenchbroom_unpack(_file, 28, _na, _ua);
    if (_r == -1) return __trenchbroom_fail(_bad);
    var _level = new TrenchBroomLevel(_options);
    _level.__data = _r;
    if (_nb > 0)
    {
        _level.__light_data = __trenchbroom_unpack(_file, 28 + _na, _nb, _ub);
        if (_level.__light_data == -1) { _level.__free(); return __trenchbroom_fail(_bad); }
    }
    var _ok = false;
    try { _ok = real(buffer_peek(_r, _ua - 4, buffer_u32)) == __TRENCHBROOM_MAGIC && __trenchbroom_compact_parse(_level, _r, _ua); } catch (_e) { _ok = false; }
    if (!_ok) { _level.__free(); return __trenchbroom_fail(_bad); }
    if (_level.options[$ "fgd"] != undefined) _level.__classes = trenchbroom_fgd_read(_level.options.fgd);
    _level.timing.read = (get_timer() - _t0) / 1000;
    __trenchbroom_grid(_level);
    if (!(_level.options[$ "light"] ?? true)) _level.light_size = 0;
    _level.timing.all = (get_timer() - _t0) / 1000;
    return _level;
}

/// @ignore Throws an error or answers false when something is wrong
function __trenchbroom_compact_parse(_level, _r, _size)
{
    buffer_seek(_r, buffer_seek_start, 0);
    _level.map_format = buffer_read(_r, buffer_string);
    _level.scale = buffer_read(_r, buffer_f64);
    __trenchbroom_read_box(_r, _level);
    _level.light_size = __trenchbroom_read_count(_r, 16384);
    _level.light_unit = buffer_read(_r, buffer_f64);
    var _has_light = buffer_read(_r, buffer_u8) == 1;
    if (_has_light && (_level.__light_data == -1 || buffer_get_size(_level.__light_data) < _level.light_size * _level.light_size * 4)) return false;
    var _classes = json_parse(buffer_read(_r, buffer_string));
    if (array_length(_classes) > 0)
    {
        _level.__classes = {};
        for (var _i = 0; _i < array_length(_classes); _i++) _level.__classes[$ _classes[_i][0]] = _classes[_i][1];
    }
    _level.warnings = json_parse(buffer_read(_r, buffer_string));
    var _n = __trenchbroom_read_many(_r, 65535, 17);
    for (var _i = 0; _i < _n; _i++)
    {
        var _t = __trenchbroom_material(_level, buffer_read(_r, buffer_string));
        _t.width = __trenchbroom_read_count(_r, 65536);
        _t.height = __trenchbroom_read_count(_r, 65536);
        _t.flags = __trenchbroom_read_count(_r, 255);
        _t.alpha = buffer_read(_r, buffer_f32);
        array_push(_level.textures, _t);
        __trenchbroom_texture_find(_level, _t);
    }
    _n = __trenchbroom_read_many(_r, 1000000, 4);
    for (var _i = 0; _i < _n; _i++)
    {
        var _g = { id: buffer_read(_r, buffer_string), name: "", is_layer: false, parent: undefined, omitted: false };
        _g.name = buffer_read(_r, buffer_string);
        var _up = buffer_read(_r, buffer_string), _bits = buffer_read(_r, buffer_u8);
        if (_up != "") _g.parent = _up;
        _g.is_layer = _bits mod 2 == 1;
        _g.omitted = _bits >= 2;
        array_push(_level.groups, _g);
    }
    var _entities = __trenchbroom_read_many(_r, 1000000, 108);
    for (var _i = 0; _i < _entities; _i++)
    {
        var _e = new TrenchBroomEntity(_level, _i);
        _e.classname = buffer_read(_r, buffer_string);
        _e.layer_name = buffer_read(_r, buffer_string);
        _e.group_name = buffer_read(_r, buffer_string);
        _n = __trenchbroom_read_many(_r, 65536, 2);
        for (var _k = 0; _k < _n; _k++)
        {
            array_push(_e.names, buffer_read(_r, buffer_string));
            array_push(_e.values, buffer_read(_r, buffer_string));
        }
        _e.x = buffer_read(_r, buffer_f64);
        _e.y = buffer_read(_r, buffer_f64);
        _e.z = buffer_read(_r, buffer_f64);
        _e.angle = buffer_read(_r, buffer_f64);
        _e.pitch = buffer_read(_r, buffer_f64);
        _e.roll = buffer_read(_r, buffer_f64);
        __trenchbroom_read_box(_r, _e);
        _e.solid = buffer_read(_r, buffer_u8) == 1;
        _n = __trenchbroom_read_many(_r, 1000000, 4);
        _e.brushes = array_create(_n, 0);
        for (var _k = 0; _k < _n; _k++) _e.brushes[_k] = real(buffer_read(_r, buffer_u32));
        array_push(_level.entities, _e);
    }
    if (_entities == 0) return false;
    _n = __trenchbroom_read_many(_r, 65535);
    var _words = [];
    for (var _i = 0; _i < _n; _i++) array_push(_words, buffer_read(_r, buffer_string));
    _n = __trenchbroom_read_many(_r, 1000000, 59);
    _level.brushes = array_create(_n, undefined);
    for (var _i = 0; _i < _n; _i++)
    {
        var _b = { entity: real(buffer_read(_r, buffer_u32)), planes: undefined, faces: undefined, x1: 0, y1: 0, z1: 0, x2: 0, y2: 0, z2: 0, solid: false, opaque: false, stamp: 0, layer_name: "", group_name: "", patch: false };
        var _bits = buffer_read(_r, buffer_u8);
        _b.solid = (_bits & 1) != 0;
        _b.opaque = (_bits & 2) != 0;
        _b.patch = (_bits & 4) != 0;
        _b.layer_name = _words[buffer_read(_r, buffer_u16)];
        _b.group_name = _words[buffer_read(_r, buffer_u16)];
        __trenchbroom_read_box(_r, _b);
        var _m = buffer_read(_r, buffer_u16), _faces = array_create(_m, undefined), _planes = array_create(_m * 4, 0);
        if (_m * 37 > _size - buffer_tell(_r)) return false;
        for (var _k = 0; _k < _m; _k++)
        {
            var _texture = buffer_read(_r, buffer_u16), _c = 0, _s = 0, _v = 0;
            _bits = buffer_read(_r, buffer_u8);
            var _nx = buffer_read(_r, buffer_f64), _ny = buffer_read(_r, buffer_f64), _nz = buffer_read(_r, buffer_f64), _d = buffer_read(_r, buffer_f64);
            _planes[_k * 4] = _nx;
            _planes[_k * 4 + 1] = _ny;
            _planes[_k * 4 + 2] = _nz;
            _planes[_k * 4 + 3] = _d;
            if ((_bits & 4) != 0)
            {
                _c = buffer_read(_r, buffer_f64);
                _s = buffer_read(_r, buffer_f64);
                _v = buffer_read(_r, buffer_f64);
            }
            var _q = buffer_read(_r, buffer_u16), _p = array_create(_q, 0);
            if (_q * 4 > _size - buffer_tell(_r)) return false;
            for (var _j = 0; _j < _q; _j++) _p[_j] = buffer_read(_r, buffer_f32);
            _faces[_k] = { texture: _texture, points: _p, nx: _nx, ny: _ny, nz: _nz, shown: (_bits & 1) != 0, hidden: (_bits & 2) != 0, u: undefined, contents: _c, surface: _s, value: _v, place: undefined };
        }
        _b.planes = _planes;
        _b.faces = _faces;
        _level.brushes[_i] = _b;
    }
    var _st = _level.stats;
    _st.brushes = real(buffer_read(_r, buffer_u32));
    _st.faces = real(buffer_read(_r, buffer_u32));
    _st.shown = real(buffer_read(_r, buffer_u32));
    _st.hidden = real(buffer_read(_r, buffer_u32));
    _st.triangles = real(buffer_read(_r, buffer_u32));
    _n = __trenchbroom_read_many(_r, 10000000, 16);
    for (var _i = 0; _i < _n; _i++)
    {
        var _e = _level.entities[real(buffer_read(_r, buffer_u32))], _texture = real(buffer_read(_r, buffer_u32)), _double = real(buffer_read(_r, buffer_u32)) == 1, _count = real(buffer_read(_r, buffer_u32));
        __trenchbroom_align(_r);
        var _at = buffer_tell(_r);
        if (!(_at + _count * __TRENCHBROOM_STRIDE <= _size) || _texture >= array_length(_level.textures)) return false;
        // the triangles stay where they are in this buffer
        array_push(_e.meshes, { texture: _texture, vertices: -1, buffer: _r, offset: _at, count: _count, double_sided: _double });
        buffer_seek(_r, buffer_seek_start, _at + _count * __TRENCHBROOM_STRIDE);
    }
    if (_has_light) return true;
    for (var _i = 0; _i < 2; _i++)
    {
        _n = real(buffer_read(_r, buffer_u32));
        if (_n == 0) continue;
        __trenchbroom_align(_r);
        var _at = buffer_tell(_r);
        if (!(_at + _n <= _size)) return false;
        var _b = buffer_create(_n, buffer_fixed, 1);
        buffer_copy(_r, _at, _n, _b, 0);
        if (_i == 0) _level.__bake_buffer = _b; else _level.__casters_buffer = _b;
        buffer_seek(_r, buffer_seek_start, _at + _n);
    }
    return true;
}

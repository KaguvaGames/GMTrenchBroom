// GMTrenchBroom: reads the text of .map files, written from public descriptions of the format. No functions for games here.

/// @ignore Splits a line into words. Words in quotes begin with a quote here
function __trenchbroom_words(_line)
{
    var _out = [], _n = string_length(_line), _word = "", _i = 1;
    while (_i <= _n)
    {
        var _c = string_char_at(_line, _i);
        if (_c == "\"")
        {
            if (_word != "") { array_push(_out, _word); _word = ""; }
            var _text = "\"";
            _i++;
            while (_i <= _n)
            {
                _c = string_char_at(_line, _i);
                if (_c == "\\" && string_char_at(_line, _i + 1) == "\"") { _text += "\""; _i += 2; continue; }
                if (_c == "\"") break;
                _text += _c;
                _i++;
            }
            array_push(_out, _text);
            _i++;
            continue;
        }
        if (_word == "" && _c == "/" && string_char_at(_line, _i + 1) == "/") break;
        if (_c == " " || _c == "\t" || _c == "\r")
        {
            if (_word != "") { array_push(_out, _word); _word = ""; }
        }
        else if (_c == "(" || _c == ")" || _c == "[" || _c == "]" || _c == "}")
        {
            if (_word != "") { array_push(_out, _word); _word = ""; }
            array_push(_out, _c);
        }
        else if (_c == "{" && _word == "")
        {
            // a bracket, or the beginning of a texture's name such as {fence
            var _next = string_char_at(_line, _i + 1);
            if (_i == _n || _next == " " || _next == "\t" || _next == "\"" || _next == "{" || _next == "}") array_push(_out, _c);
            else _word = _c;
        }
        else _word += _c;
        _i++;
    }
    if (_word != "") array_push(_out, _word);
    return _out;
}

/// @ignore A face from its words: [nx, ny, nz, d, ux, uy, uz, u, vx, vy, vz, v, texture, contents, surface, value] in game places (scale 1).
/// undefined when the three points don't make a plane. Throws an error when a word should be a number and isn't.
function __trenchbroom_face(_w, _level)
{
    var _ax = real(_w[1]), _ay = real(_w[2]), _az = real(_w[3]);
    var _bx = real(_w[6]), _by = real(_w[7]), _bz = real(_w[8]);
    var _cx = real(_w[11]), _cy = real(_w[12]), _cz = real(_w[13]);
    var _px = _cx - _ax, _py = _cy - _ay, _pz = _cz - _az, _qx = _bx - _ax, _qy = _by - _ay, _qz = _bz - _az;
    var _nx = _py * _qz - _pz * _qy, _ny = _pz * _qx - _px * _qz, _nz = _px * _qy - _py * _qx;
    var _length = sqrt(_nx * _nx + _ny * _ny + _nz * _nz);
    if (!(_length > 0.0001 && _length < 1000000000000)) return undefined;
    _nx /= _length;
    _ny /= _length;
    _nz /= _length;
    // the axis it looks at most, for the Standard format: up before east before north. A side at exactly 45 degrees is decided by the last digit
    // of these numbers, in the editor too, so they are worked out in the same order and compared without GameMaker's tolerance
    var _most = (abs(_nx) - abs(_nz)) * 100000000000000000 > 0.5 ? 0 : 2;
    if ((abs(_ny) - (_most == 0 ? abs(_nx) : abs(_nz))) * 100000000000000000 > 0.5) _most = 1;
    // a plane that should be straight is straight
    if ((abs(_ny) + abs(_nz)) * 1000000 < 1) { _nx = sign(_nx); _ny = 0; _nz = 0; }
    else if ((abs(_nx) + abs(_nz)) * 1000000 < 1) { _nx = 0; _ny = sign(_ny); _nz = 0; }
    else if ((abs(_nx) + abs(_ny)) * 1000000 < 1) { _nx = 0; _ny = 0; _nz = sign(_nz); }
    var _d = _nx * _bx + _ny * _by + _nz * _bz;
    var _name = _w[15], _u = undefined, _v = undefined, _count = array_length(_w), _next = 21;
    if (string_char_at(_name, 1) == "\"") _name = string_delete(_name, 1, 1);
    if (_w[16] == "[")
    {
        // Valve 220: the two axes are written down. The angle after them is only for the editor
        var _sx = real(_w[29]), _sy = real(_w[30]);
        if (_sx == 0) _sx = 1;
        if (_sy == 0) _sy = 1;
        _u = [real(_w[17]) / _sx, real(_w[18]) / _sx, real(_w[19]) / _sx, real(_w[20])];
        _v = [real(_w[23]) / _sy, real(_w[24]) / _sy, real(_w[25]) / _sy, real(_w[26])];
        _next = 31;
        _level.map_format = "Valve";
    }
    else
    {
        // Standard: the picture is laid on along the axis the face looks at most, then turned
        var _turn = real(_w[18]), _sx = real(_w[19]), _sy = real(_w[20]), _cos = dcos(_turn), _sin = dsin(_turn);
        if (_sx == 0) _sx = 1;
        if (_sy == 0) _sy = 1;
        if (_most == 2)
        {
            _u = [_cos / _sx, _sin / _sx, 0, real(_w[16])];
            _v = [_sin / _sy, -_cos / _sy, 0, real(_w[17])];
        }
        else if (_most == 0)
        {
            _u = [0, _cos / _sx, _sin / _sx, real(_w[16])];
            _v = [0, _sin / _sy, -_cos / _sy, real(_w[17])];
        }
        else
        {
            _u = [_cos / _sx, 0, _sin / _sx, real(_w[16])];
            _v = [_sin / _sy, 0, -_cos / _sy, real(_w[17])];
        }
        if (_level.map_format == "") _level.map_format = "Standard";
    }
    var _contents = 0, _surface = 0, _value = 0;
    if (_count >= _next + 3)
    {
        _contents = real(_w[_next]);
        _surface = real(_w[_next + 1]);
        _value = real(_w[_next + 2]);
    }
    if (is_nan(_u[0] + _u[1] + _u[2] + _u[3] + _v[0] + _v[1] + _v[2] + _v[3] + _d)) return undefined;
    return [_nx, -_ny, _nz, _d, _u[0], -_u[1], _u[2], _u[3], _v[0], -_v[1], _v[2], _v[3], _name, _contents, _surface, _value];
}

/// @ignore Reads the text of a .map file: an array of { names, values, brushes, patches }, or undefined
function __trenchbroom_parse(_level, _text)
{
    var _lines = string_split(_text, "\n"), _count = array_length(_lines), _entities = [], _entity = undefined;
    var _place = 0;             // 0: between entities, 1: in an entity, 2: in a brush, 3 and more: in something inside a brush
    var _faces = [], _words = [], _key = undefined, _kind = "", _bad = 0;
    for (var _l = 0; _l < _count; _l++)
    {
        var _line = string_trim(_lines[_l]);
        if (_line == "") continue;
        var _first = string_char_at(_line, 1), _w = undefined;
        if (_first == "(" && _place == 2 && _kind == "" && string_pos("//", _line) == 0)
        {
            _w = string_split(_line, " ", true);
            if (array_length(_w) >= 21 && array_length(_w) <= 34 && _w[0] == "(" && _w[4] == ")" && _w[9] == ")" && _w[14] == ")" && array_length(_words) == 0 && string_char_at(_w[15], 1) != "\"")
            {
                var _face = undefined;
                try { _face = __trenchbroom_face(_w, _level); } catch (_e) { _face = undefined; }
                if (_face == undefined) { _bad++; _level.__warn($"line {_l + 1}: a face that can't be read"); }
                else array_push(_faces, _face);
                continue;
            }
            _w = undefined;
        }
        else if (_first == "/" && string_char_at(_line, 2) == "/") continue;
        else if (_first == "\"" && _place == 1 && _key == undefined && string_pos("\\", _line) == 0)
        {
            var _q = string_split(_line, "\"");
            if (array_length(_q) == 5 && string_trim(_q[2]) == "" && string_trim(_q[4]) == "")
            {
                array_push(_entity.names, _q[1]);
                array_push(_entity.values, _q[3]);
                continue;
            }
        }
        // anything else, word by word
        _w = __trenchbroom_words(_line);
        for (var _i = 0; _i < array_length(_w); _i++)
        {
            var _t = _w[_i];
            if (_t == "{")
            {
                if (_place == 0)
                {
                    _entity = { names: [], values: [], brushes: [], patches: [] };
                    _key = undefined;
                }
                else if (_place == 1) { _faces = []; _words = []; _kind = ""; _bad = 0; }
                _place++;
            }
            else if (_t == "}")
            {
                _place--;
                if (_place < 0) return __trenchbroom_fail($"this isn't a .map file: a closing bracket too many in line {_l + 1}");
                if (_place == 0) { array_push(_entities, _entity); _entity = undefined; }
                else if (_place == 1)
                {
                    if (_kind == "")
                    {
                        if (array_length(_words) > 0) _bad += __trenchbroom_face_add(_faces, _words, _level, _l);
                        if (_bad > 0) _level.__warn($"line {_l + 1}: the brush that ends here was left out, because not all of its faces can be read");
                        else array_push(_entity.brushes, _faces);
                    }
                    else if (_kind == "patchDef2" || _kind == "patchDef3")
                    {
                        var _patch = __trenchbroom_patch_read(_words, _kind == "patchDef3");
                        if (_patch == undefined) _level.__warn($"line {_l + 1}: a patch that can't be read");
                        else array_push(_entity.patches, _patch);
                    }
                    _words = [];
                }
            }
            else if (_place == 0) return __trenchbroom_fail($"this isn't a .map file: \"{string_copy(_line, 1, 40)}\" in line {_l + 1}");
            else if (_place == 1)
            {
                if (string_char_at(_t, 1) != "\"") { _level.__warn($"line {_l + 1}: \"{string_copy(_t, 1, 40)}\" doesn't belong there"); continue; }
                if (_key == undefined) _key = string_delete(_t, 1, 1);
                else
                {
                    array_push(_entity.names, _key);
                    array_push(_entity.values, string_delete(_t, 1, 1));
                    _key = undefined;
                }
            }
            else if (_place == 2 && _kind == "" && _t != "(" && array_length(_words) == 0)
            {
                _kind = _t;
                if (_kind != "patchDef2" && _kind != "patchDef3") _level.__warn($"line {_l + 1}: a shape of the kind \"{string_copy(_kind, 1, 20)}\" isn't supported and was left out");
            }
            else if (_kind == "")
            {
                if (_t == "(" && array_length(_words) >= 21) { _bad += __trenchbroom_face_add(_faces, _words, _level, _l); _words = []; }
                array_push(_words, _t);
            }
            else if (_place == 3) array_push(_words, _t);
        }
    }
    if (_place > 0)
    {
        _level.__warn("the file ends in the middle of something: is it whole?");
        if (_entity != undefined) array_push(_entities, _entity);
    }
    if (array_length(_entities) == 0) return __trenchbroom_fail("there is nothing in the file");
    return _entities;
}

/// @ignore Adds a face, or says that it can't be read: 0 or 1
function __trenchbroom_face_add(_faces, _words, _level, _line)
{
    var _face = undefined;
    if (array_length(_words) >= 21) { try { _face = __trenchbroom_face(_words, _level); } catch (_e) { _face = undefined; } }
    if (_face == undefined) { _level.__warn($"line {_line + 1}: a face that can't be read"); return 1; }
    array_push(_faces, _face);
    return 0;
}

/// @ignore Reads: texture ( width height 0 0 0 ) ( ( ( x y z u v ) ... ) ... ). patchDef3 has two numbers of steps after the height
function __trenchbroom_patch_read(_w, _fixed)
{
    try
    {
        var _name = _w[0], _width = real(_w[2]), _height = real(_w[3]), _steps = _fixed ? [real(_w[4]), real(_w[5])] : undefined;
        if (string_char_at(_name, 1) == "\"") _name = string_delete(_name, 1, 1);
        if (_width < 3 || _height < 3 || _width > 129 || _height > 129 || _width mod 2 == 0 || _height mod 2 == 0) return undefined;
        var _points = [], _i = 1, _n = array_length(_w);
        while (_i < _n && _w[_i] != ")") _i++;
        for (_i++; _i < _n; _i++) if (_w[_i] != "(" && _w[_i] != ")") array_push(_points, real(_w[_i]));
        if (array_length(_points) != _width * _height * 5) return undefined;
        return { name: _name, width: _width, height: _height, points: _points, steps: _steps };
    }
    catch (_e) { return undefined; }
}

// GMTrenchBroom -> GMRender3D: a level as nodes of a scene, with its lamps. Copy this script into a project that has both extensions.

/// @func trenchbroom_to_render3d(level, scene, [options])
/// @desc Makes nodes for the world and for each entity with brushes, materials with the level's pictures, and lights for its lamps. The light
///       is that of GMRender3D then, not the baked one.
/// @param {Struct.TrenchBroomLevel} level load it with a scale such as 1 / 32: GMRender3D counts in metres. The option light: false saves time
/// @param {Real} scene of render3d_scene_create
/// @param {Struct} [options] lamps (true), shadows (4: how many lamps throw shadows, the strongest first; suns always do), roughness (0.9),
///        material: a function (texture of the level) -> a material of yours, or undefined
/// @returns {Struct} { nodes: one for each entity (0: none), lamps, materials, meshes, textures }
function trenchbroom_to_render3d(_level, _scene, _options = undefined)
{
    var _o = _options ?? {}, _custom = _o[$ "material"], _out = { nodes: array_create(array_length(_level.entities), 0), lamps: [], materials: [], meshes: [], textures: [] };
    var _materials = array_create(array_length(_level.textures) * 2, 0);
    for (var _i = 0; _i < array_length(_level.entities); _i++)
    {
        var _e = _level.entities[_i];
        if (array_length(_e.meshes) == 0) continue;
        var _node = render3d_node_create(_scene, 0);
        _out.nodes[_i] = _node;
        for (var _k = 0; _k < array_length(_e.meshes); _k++)
        {
            var _m = _e.meshes[_k], _slot = _m.texture * 2 + (_m.double_sided ? 1 : 0), _t = _level.textures[_m.texture];
            if (_materials[_slot] == 0)
            {
                var _mat = _custom == undefined ? undefined : _custom(_t);
                if (_mat == undefined)
                {
                    var _holes = (_t.flags & TrenchBroomMaterial.Holes) != 0, _through = (_t.flags & TrenchBroomMaterial.SeeThrough) != 0;
                    _mat = render3d_material_create(0);                                     // Render3DMaterial.Lit
                    render3d_material_set(_mat, 1, _o[$ "roughness"] ?? 0.9);               // Roughness
                    if (_holes) { render3d_material_set(_mat, 5, 1); render3d_material_set(_mat, 4, 0.5); }
                    if (_through) { render3d_material_set(_mat, 5, 2); render3d_material_set(_mat, 3, _t.alpha); render3d_material_set(_mat, 1, 0.1); }
                    if (_holes || _through || _m.double_sided) render3d_material_set(_mat, 6, 1);
                    if (_t.sprite != -1 && sprite_exists(_t.sprite))
                    {
                        var _picture = render3d_texture_create_from_sprite(_t.sprite, _t.image);
                        if (_picture > 0) { render3d_material_set_texture(_mat, 0, _picture); array_push(_out.textures, _picture); }
                    }
                    array_push(_out.materials, _mat);
                }
                _materials[_slot] = _mat;
            }
            // Position 1, Normal 2, Color 4, Texcoord 8, Texcoord2 32
            var _mesh = render3d_mesh_create_buffer(_m.buffer, _m.offset, _m.count, 47, _m.buffer, 0, 0, 0);
            if (_mesh <= 0) continue;
            array_push(_out.meshes, _mesh);
            render3d_node_set_parent(render3d_node_create_mesh(_scene, _mesh, _materials[_slot]), _node, false);
        }
    }
    trenchbroom_render3d_follow(_level, _out);
    if (!(_o[$ "lamps"] ?? true)) return _out;
    var _lights = [], _all = __trenchbroom_lights(_level), _shadows = _o[$ "shadows"] ?? 4;
    for (var _i = 0; _i < array_length(_all); _i++) if (_all[_i].kind < 3) array_push(_lights, _all[_i]);
    array_sort(_lights, function(_a, _b) { return (_b.kind == 2 ? 1000000 : _b.power) > (_a.kind == 2 ? 1000000 : _a.power) ? 1 : -1; });
    for (var _i = 0; _i < array_length(_lights); _i++)
    {
        var _l = _lights[_i], _lamp = render3d_node_create_light(_scene, _l.kind == 2 ? 0 : (_l.kind == 1 ? 2 : 1));     // Sun, Spot, Point
        if (_lamp <= 0) continue;
        render3d_light_set_color(_lamp, make_color_rgb(_l.red * 255, _l.green * 255, _l.blue * 255));
        render3d_node_set_position(_lamp, _l.x, _l.y, _l.z);
        if (_l.kind > 0) render3d_node_look_at(_lamp, _l.x + _l.dx, _l.y + _l.dy, _l.z + _l.dz);
        if (_l.kind == 2) render3d_light_set(_lamp, 0, _l.power * 3);
        else
        {
            // about as bright as the baked light half the way to where it ends
            render3d_light_set(_lamp, 0, 6 * _l.power * _l.power);
            render3d_light_set(_lamp, 1, _l.power * 1.5);
            if (_l.kind == 1) render3d_light_set(_lamp, 3, darccos(_l.outer) * 2);
        }
        render3d_light_set(_lamp, 5, (_l.kind == 2 || _i < _shadows) ? 1 : 0);
        array_push(_out.lamps, _lamp);
    }
    return _out;
}

/// @func trenchbroom_render3d_follow(level, link)
/// @desc Brings the nodes of doors and lifts where trenchbroom_entity_move put them. Call it once a step.
/// @param {Struct.TrenchBroomLevel} level
/// @param {Struct} link what trenchbroom_to_render3d returned
function trenchbroom_render3d_follow(_level, _link)
{
    for (var _i = 1; _i < array_length(_link.nodes); _i++) if (_link.nodes[_i] != 0) render3d_node_set_matrix(_link.nodes[_i], trenchbroom_entity_matrix(_level.entities[_i]));
}

/// @func trenchbroom_render3d_free(link)
/// @desc Takes away the nodes, meshes, materials and lamps that trenchbroom_to_render3d made. Before freeing the level.
/// @param {Struct} link
function trenchbroom_render3d_free(_link)
{
    for (var _i = 0; _i < array_length(_link.lamps); _i++) render3d_node_destroy(_link.lamps[_i]);
    for (var _i = 0; _i < array_length(_link.nodes); _i++) if (_link.nodes[_i] != 0) render3d_node_destroy(_link.nodes[_i]);
    for (var _i = 0; _i < array_length(_link.meshes); _i++) render3d_mesh_destroy(_link.meshes[_i]);
    for (var _i = 0; _i < array_length(_link.materials); _i++) render3d_material_destroy(_link.materials[_i]);
    for (var _i = 0; _i < array_length(_link.textures); _i++) render3d_texture_destroy(_link.textures[_i]);
}

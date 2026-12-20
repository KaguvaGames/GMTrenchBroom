/// Something to pick up. worth comes from the editor
var _l = trenchbroom_light_at(tb_level, x, y, z);
light = make_color_rgb(clamp(_l[0] * 260 + 40, 0, 255), clamp(_l[1] * 200 + 30, 0, 255), clamp(_l[2] * 70 + 10, 0, 255));
dark = merge_color(light, c_black, 0.4);
age = random(360);
draw_coin = function()
{
    age += 2.5;
    matrix_set(matrix_world, matrix_build(x, y, z + dsin(age * 1.4) * 4, 0, 0, age, 1, 1, 1));
    static _v = -1;
    static _f = -1;
    if (_v == -1)
    {
        vertex_format_begin();
        vertex_format_add_position_3d();
        vertex_format_add_color();
        vertex_format_add_texcoord();
        _f = vertex_format_end();
        _v = vertex_create_buffer();
        vertex_begin(_v, _f);
        for (var _i = 0; _i < 16; _i++)
        {
            var _a = _i * 22.5, _b = _a + 22.5, _p = [[0, 2, 0], [dcos(_a) * 9, 2, dsin(_a) * 9], [dcos(_b) * 9, 2, dsin(_b) * 9], [0, -2, 0], [dcos(_b) * 9, -2, dsin(_b) * 9], [dcos(_a) * 9, -2, dsin(_a) * 9],
                [dcos(_a) * 9, 2, dsin(_a) * 9], [dcos(_a) * 9, -2, dsin(_a) * 9], [dcos(_b) * 9, 2, dsin(_b) * 9], [dcos(_b) * 9, 2, dsin(_b) * 9], [dcos(_a) * 9, -2, dsin(_a) * 9], [dcos(_b) * 9, -2, dsin(_b) * 9]];
            for (var _k = 0; _k < 12; _k++) { vertex_position_3d(_v, _p[_k][0], _p[_k][1], _p[_k][2]); vertex_color(_v, _k < 6 ? #FFD24A : #B8862A, 1); vertex_texcoord(_v, 0, 0); }
        }
        vertex_end(_v);
        vertex_freeze(_v);
    }
    vertex_submit(_v, pr_trianglelist, -1);
    matrix_set(matrix_world, matrix_build_identity());
};

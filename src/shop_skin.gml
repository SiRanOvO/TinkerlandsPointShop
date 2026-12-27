// Recolour the game's own slot and button pixels. Preserve transparent cutouts,
// bevels and any colours introduced by a newer build of the game.
function PointShop_TintControl(_sprite, _w, _h, _count, _palette) {
    var _target = surface_create(_w, _h), _result = undefined;
    var _buf = buffer_create(4 * _w * _h, buffer_fixed, 1);
    for (var _i = 0; _i < _count; _i++) {
        surface_set_target(_target);
        draw_clear_alpha(c_black, 0);
        draw_sprite_stretched_ext(_sprite, _i, 0, 0, _w, _h, c_white, 1);
        surface_reset_target();
        buffer_get_surface(_buf, _target, 0);
        surface_set_target(_target);
        draw_clear_alpha(c_black, 0);
        for (var _j = 0; _j < _w * _h; _j++) {
            var _pixel = buffer_peek(_buf, 4 * _j, buffer_u32);
            var _alpha = (_pixel >> 24) & 255;
            if (_alpha == 0) continue;
            var _rgb = _pixel & $ffffff;
            draw_set_alpha(_alpha / 255);
            draw_point_colour(_j mod _w, _j div _w, variable_struct_get(_palette, string(_rgb)) ?? _rgb);
        }
        surface_reset_target();
        if (_i == 0) _result = sprite_create_from_surface(_target, 0, 0, _w, _h, false, false, 0, 0);
        else sprite_add_from_surface(_result, _target, 0, 0, _w, _h, false, false);
    }
    buffer_delete(_buf);
    surface_free(_target);
    draw_set_alpha(1);
    return _result;
}

function PointShop_PixelTile(_source, _w, _h, _frame) {
    var _target = surface_create(_w, _h);
    surface_set_target(_target);
    draw_clear_alpha(c_black, 0);
    draw_sprite_stretched_ext(_source, _frame, 0, 0, _w, _h, c_white, 1);
    surface_reset_target();
    var _sprite = sprite_create_from_surface(_target, 0, 0, _w, _h, false, false, 0, 0);
    surface_free(_target);
    return _sprite;
}

// Resolve the nine-slice in GUI units, then rasterize for the current window.
// The slots have square texels so their four sides stay equally thick.
function PointShop_SlotPixels(_source, _g) {
    var _side = _g.side, _target = surface_create(_side, _side), _result = undefined;
    for (var _i = 0; _i < 3; _i++) {
        var _pad = _i == 2 ? 2 * _g.pen : 0, _size = _side - 2 * _pad;
        surface_set_target(_target);
        draw_clear_alpha(c_black, 0);
        draw_sprite_stretched_ext(_source, _i, _pad, _pad, _size, _size, c_white, 1);
        surface_reset_target();
        if (_i == 0) _result = sprite_create_from_surface(_target, 0, 0, _side, _side, false, false, 0, 0);
        else sprite_add_from_surface(_result, _target, 0, 0, _side, _side, false, false);
    }
    surface_free(_target);
    return _result;
}

// A seven-unit cross with a one-unit outline. Both diagonals use the same
// integer centre and their hover frame changes only the ink.
function PointShop_DrawCross(_x, _y, _unit, _outline, _ink) {
    draw_set_color(_ink);
    for (var _i = -_outline; _i < 7 + _outline; _i++) {
        var _row = clamp(_i, 0, 6), _d = min(_row, 6 - _row);
        var _a = max(0, _d - 1) - _outline, _b = _d + 2 + _outline;
        var _top = _y + _i * _unit;
        draw_rectangle(_x + _a*_unit, _top, _x + _b*_unit, _top + _unit, false);
        draw_rectangle(_x + (7-_b)*_unit, _top, _x + (7-_a)*_unit, _top + _unit, false);
    }
}

function PointShop_ClosePixels(_g, _skin) {
    var _rect = _g.buttonPixels, _w = _rect[2], _h = _rect[3];
    var _unit = max(1, round(_w / 14));
    var _x = round(_rect[0] + (_w - 7*_unit) / 2) - _rect[0];
    var _y = round(_rect[1] + (_h - _g.pen - 7*_unit) / 2) - _rect[1];
    var _target = surface_create(_w, _h), _result = undefined;
    for (var _i = 0; _i < 2; _i++) {
        surface_set_target(_target);
        draw_clear_alpha(c_black, 0);
        draw_sprite_stretched_ext(_skin.button, 0, 0, 0, _w, _h, c_white, 1);
        PointShop_DrawCross(_x, _y, _unit, 1, _skin.shadow);
        PointShop_DrawCross(_x, _y, _unit, 0, _i == 0 ? _skin.gold : _skin.text);
        surface_reset_target();
        if (_i == 0) _result = sprite_create_from_surface(_target, 0, 0, _w, _h, false, false, 0, 0);
        else sprite_add_from_surface(_result, _target, 0, 0, _w, _h, false, false);
    }
    surface_free(_target);
    return _result;
}

function PointShop_MakeSkin() {
    var _s = {field:make_color_rgb(33, 28, 54), nav:make_color_rgb(53, 45, 76), slot:make_color_rgb(71, 60, 99), hover:make_color_rgb(81, 73, 117),
        rail:make_color_rgb(48, 38, 65), rule:make_color_rgb(116, 100, 139), gold:make_color_rgb(248, 212, 137), rim:make_color_rgb(150, 128, 165), shadow:make_color_rgb(32, 22, 47),
        active:make_color_rgb(66, 83, 101), accent:make_color_rgb(158, 225, 206), text:make_color_rgb(248, 241, 223), muted:make_color_rgb(214, 202, 226), ready:make_color_rgb(155, 232, 202),
        badge:asset_get_index("sprGUIIngameIconShop"), panel:asset_get_index("sprGUI9SliceBasic"),
        frame:undefined};
    var _ink = {};
    variable_struct_set(_ink, string(make_color_rgb(182, 128, 105)), _s.nav);
    variable_struct_set(_ink, string(make_color_rgb(126, 69, 76)), make_color_rgb(39, 31, 58));
    variable_struct_set(_ink, string(make_color_rgb(207, 165, 130)), make_color_rgb(64, 54, 90));
    variable_struct_set(_ink, string(make_color_rgb(187, 130, 117)), make_color_rgb(50, 41, 64));
    variable_struct_set(_ink, string(make_color_rgb(212, 180, 105)), make_color_rgb(104, 87, 120));
    variable_struct_set(_ink, string(make_color_rgb(104, 104, 0)), make_color_rgb(104, 87, 120));
    _s.tiles = PointShop_TintControl(asset_get_index("sprGUIIngameInventorySlot"), 20, 20, 3, _ink);
    return _s;
}

function PointShop_PrepareShopArt(_ui, _g) {
    var _blend = gpu_get_blendenable(), _filter = gpu_get_texfilter();
    var _alpha = draw_get_alpha(), _colour = draw_get_color();
    gpu_set_blendenable(false);
    gpu_set_texfilter(false);
    draw_set_color(c_white);
    draw_set_alpha(1);
    if (is_undefined(_ui.skin)) _ui.skin = PointShop_MakeSkin();
    var _s = _ui.skin;
    if (!is_undefined(_s.frame)) {
        sprite_delete(_s.frame);
        sprite_delete(_s.slots);
        sprite_delete(_s.close);
    }
    var _w = round(_g.close[2] * _g.z), _h = round(_g.close[3] * _g.z);
    if (!variable_struct_exists(_s, "button") || sprite_get_width(_s.button) != _w || sprite_get_height(_s.button) != _h) {
        if (variable_struct_exists(_s, "button")) sprite_delete(_s.button);
        var _ink = {};
        variable_struct_set(_ink, string(make_color_rgb(27, 9, 25)), _s.shadow);
        variable_struct_set(_ink, string(make_color_rgb(161, 108, 89)), make_color_rgb(89, 77, 117));
        variable_struct_set(_ink, string(make_color_rgb(126, 69, 76)), make_color_rgb(60, 49, 83));
        _s.button = PointShop_TintControl(asset_get_index("sprGUI9SliceButton02"), _w, _h, 1, _ink);
    }
    var _panel = PointShop_PixelTile(_s.panel, round(_g.bounds[2]*_g.z), round(_g.bounds[3]*_g.z), 2);
    _s.frame = PointShop_PixelTile(_panel, _g.framePixels[2], _g.framePixels[3], 0);
    sprite_delete(_panel);
    _s.slots = PointShop_SlotPixels(_s.tiles, _g);
    _s.close = PointShop_ClosePixels(_g, _s);
    gpu_set_blendenable(_blend);
    gpu_set_texfilter(_filter);
    draw_set_color(_colour);
    draw_set_alpha(_alpha);
}

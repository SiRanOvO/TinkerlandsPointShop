// Build the coin at runtime from existing native resources; no game art is
// packaged. Keep copper's frames/opacity/origin, with platinum RGB ramps.
function PointShop_CoinLuma(_colour) {
    return colour_get_red(_colour) * 2126 + colour_get_green(_colour) * 7152 + colour_get_blue(_colour) * 722;
}

function PointShop_SampleSprite(_sprite, _surface) {
    var _frames = [], _palette = [], _seen = {};
    var _w = sprite_get_width(_sprite), _h = sprite_get_height(_sprite);
    // Both sprites use the larger surface. Read it once per frame using its full row stride.
    var _pitch = surface_get_width(_surface);
    var _buf = buffer_create(4 * _pitch * surface_get_height(_surface), buffer_fixed, 1);
    for (var _f = 0; _f < sprite_get_number(_sprite); _f++) {
        surface_set_target(_surface);
        draw_clear_alpha(c_black, 0);
        draw_sprite_ext(_sprite, _f, sprite_get_xoffset(_sprite), sprite_get_yoffset(_sprite), 1, 1, 0, c_white, 1);
        surface_reset_target();
        buffer_get_surface(_buf, _surface, 0);
        var _pixels = [];
        for (var _y = 0; _y < _h; _y++) for (var _x = 0; _x < _w; _x++) {
            var _pixel = buffer_peek(_buf, 4 * (_y * _pitch + _x), buffer_u32);
            array_push(_pixels, _pixel);
            if (((_pixel >> 24) & 255) == 0) continue;
            var _rgb = _pixel & $ffffff, _key = string(_rgb);
            if (!variable_struct_exists(_seen, _key)) {
                variable_struct_set(_seen, _key, true);
                array_push(_palette, _rgb);
            }
        }
        array_push(_frames, _pixels);
    }
    buffer_delete(_buf);
    array_sort(_palette, function(_lhs, _rhs) { return PointShop_CoinLuma(_lhs) - PointShop_CoinLuma(_rhs); });
    return {frames: _frames, palette: _palette};
}

function PointShop_BuildCoinArt() {
    var _platinum = asset_get_index("sprItemCoinPlatinum"), _copper = asset_get_index("sprItemCoinCopper");
    var _w = sprite_get_width(_copper), _h = sprite_get_height(_copper);
    var _s = surface_create(max(_w, sprite_get_width(_platinum)), max(_h, sprite_get_height(_platinum)));
    if (!surface_exists(_s)) return undefined;
    var _oldAlpha = draw_get_alpha(), _oldBlend = gpu_get_blendenable(), _oldFilter = gpu_get_texfilter();
    gpu_set_blendenable(false); gpu_set_texfilter(false);
    var _c = PointShop_SampleSprite(_copper, _s), _p = PointShop_SampleSprite(_platinum, _s);
    var _palette = {};
    var _pLast = array_length(_p.palette) - 1, _cLast = array_length(_c.palette) - 1;
    for (var _i = 0; _i <= _cLast; _i++)
        variable_struct_set(_palette, string(_c.palette[_i]), _p.palette[round(_i * _pLast / max(1, _cLast))]);
    var _result = undefined;
    for (var _f = 0; _f < array_length(_c.frames); _f++) {
        var _frame = _c.frames[_f];
        surface_set_target(_s);
        draw_clear_alpha(c_black, 0);
        for (var _y = 0; _y < _h; _y++) for (var _x = 0; _x < _w; _x++) {
            var _pixel = _frame[_y * _w + _x], _alpha = (_pixel >> 24) & 255;
            if (_alpha == 0) continue;
            draw_set_alpha(_alpha / 255);
            draw_point_colour(_x, _y, variable_struct_get(_palette, string(_pixel & $ffffff)));
        }
        surface_reset_target();
        if (_f == 0) _result = sprite_create_from_surface(_s, 0, 0, _w, _h, false, false,
            sprite_get_xoffset(_copper), sprite_get_yoffset(_copper));
        else sprite_add_from_surface(_result, _s, 0, 0, _w, _h, false, false);
    }
    draw_set_alpha(_oldAlpha); gpu_set_blendenable(_oldBlend); gpu_set_texfilter(_oldFilter);
    surface_free(_s);
    sprite_set_speed(_result, sprite_get_speed(_copper), sprite_get_speed_type(_copper));
    return _result;
}

function PointShop_CoinSprite() {
    var _art = variable_global_get("__PointShopCoinArt");
    return is_undefined(_art) ? asset_get_index("sprItemCoinCopper") : _art;
}

// Keep the round pickup notification sampling independently of the smaller
// carried/ground icon. The original B sprite remains the shop source.
function PointShop_BuildCoinIcon(_sprite, _delta) {
    var _w = sprite_get_width(_sprite) + _delta, _h = sprite_get_height(_sprite) + _delta;
    var _surface = surface_create(_w, _h);
    if (!surface_exists(_surface)) return _sprite;
    var _oldBlend = gpu_get_blendenable(), _oldFilter = gpu_get_texfilter();
    gpu_set_blendenable(false); gpu_set_texfilter(false);
    surface_set_target(_surface);
    draw_clear_alpha(c_black, 0);
    draw_sprite_stretched_ext(_sprite, 0, 0, 0, _w, _h, c_white, 1);
    surface_reset_target();
    gpu_set_blendenable(_oldBlend); gpu_set_texfilter(_oldFilter);
    var _icon = sprite_create_from_surface(_surface, 0, 0, _w, _h, false, false,
        sprite_get_xoffset(_sprite), sprite_get_yoffset(_sprite));
    surface_free(_surface);
    return _icon;
}

function PointShop_SyncCoinName(_coins) {
    var _locale = variable_global_get("__LANG_ENUM");
    if (_coins.coinNameLocale == _locale) return;
    var _id = ds_map_find_value(variable_global_get("__DICTIONARY_DB_ITEM__"), "PointShop@point_coin");
    if (is_undefined(_id)) return;
    var _rows = variable_global_get("__DB_ITEM"), _field = variable_global_get("__STR_E_ITEM_DATA").name;
    var _row = _rows[_id];
    _row[_field] = PointShop_Text("Points", "积分");
    _rows[_id] = _row;
    variable_global_set("__DB_ITEM", _rows);
    _coins.coinNameLocale = _locale;
}

OnModLoad(function() { variable_global_set("__PointShopCoinArt", undefined); });
OnModDrawGUIEnd(function() {
    PointShop_SyncCoinName(variable_global_get("__PointShopCoins"));
    if (!is_undefined(variable_global_get("__PointShopCoinArt"))) return;
    var _rows = variable_global_get("__DB_ITEM"), _fields = variable_global_get("__STR_E_ITEM_DATA");
    var _sprite = PointShop_BuildCoinArt();
    if (is_undefined(_sprite)) return;
    var _icon = PointShop_BuildCoinIcon(_sprite, -1), _noticeIcon = PointShop_BuildCoinIcon(_sprite, 1);
    for (var _i = 0; _i < array_length(_rows); _i++) {
        var _row = _rows[_i];
        if (!is_array(_row)) continue;
        if (_row[1] == "PointShop@point_coin") {
            _row[_fields.icon] = _icon;
            _row[_fields.ingame_sprite] = _icon;
        } else if (_row[1] == "PointShop@island_notice_placeholder") {
            _row[_fields.icon] = _noticeIcon;
            _row[_fields.ingame_sprite] = _sprite;
        } else continue;
        _rows[_i] = _row;
    }
    variable_global_set("__DB_ITEM", _rows);
    variable_global_set("__PointShopCoinArt", _sprite);
});

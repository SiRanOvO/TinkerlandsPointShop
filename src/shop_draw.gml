function PointShop_Box(_g, _x, _y, _w, _h, _colour) {
    draw_set_color(_colour);
    draw_rectangle(_g.x + _x * _g.z, _g.y + _y * _g.z, _g.x + (_x + _w) * _g.z, _g.y + (_y + _h) * _g.z, false);
}

function PointShop_Line(_g, _x, _y, _text, _colour, _scale = 1, _align = 4) {
    GUI.DrawText(_g.x + _x * _g.z, _g.y + _y * _g.z, _text, _align, _colour, 1, _scale * _g.z);
}

function PointShop_ShopGlyphs(_ui) {
    var _fonts = variable_global_get("__FONTS"), _locale = variable_global_get("__LANG_ENUM");
    if (_ui.font == _fonts.normal && _ui.locale == _locale && _ui.fontRows == _ui.branches) return;
    var _text = "积分商店币兑换暂无商品不足蓝图交付失败搜索名称未找到匹配先到达该岛屿类型［］";
    for (var _i = 0; _i < array_length(_ui.branches); _i++) {
        var _branch = _ui.branches[_i];
        _text += _branch.name[1];
        for (var _j = 0; _j < array_length(_branch.rows); _j++) {
            var _row = _branch.rows[_j], _paths = variable_struct_get(_row, "alternates");
            _text += _row.lockLabel[1] + PointShop_ShopItemName(_row);
            if (is_struct(_row.gate) && variable_struct_exists(_row.gate, "accessLabel")) _text += _row.gate.accessLabel[1];
            if (!is_undefined(_paths))
                for (var _k = 0; _k < array_length(_paths); _k++) _text += _paths[_k].lockLabel[1];
        }
    }
    var _ensure = method(undefined, asset_get_index("font_ttf_ensure"));
    _ensure(_text, _fonts.normalString);
    _ui.font = _fonts.normal; _ui.locale = _locale; _ui.fontRows = _ui.branches;
}

function PointShop_ShopTextWidth(_ui, _text) {
    // Measure the font and scale used by GUI.DrawText, not the raw TTF size.
    var _font = variable_global_get("__FONTS").normalString;
    var _element = _ui.measure("[" + _font + "]" + _text);
    _element.starting_format(_font, c_white);
    return _element.get_width();
}

function PointShop_ShopFit(_text, _width, _scale) {
    var _ui = PointShop_ShopState(), _nativeScale = _ui.textScale(_scale);
    if (PointShop_ShopTextWidth(_ui, _text) * _nativeScale <= _width) return _text;
    var _n = string_length(_text);
    while (_n > 0 && PointShop_ShopTextWidth(_ui, string_copy(_text, 1, _n) + "...") * _nativeScale > _width) _n--;
    return string_copy(_text, 1, _n) + "...";
}

function PointShop_FitTextScale(_ui, _text, _width, _base) {
    return _base * min(1, _width / max(1, PointShop_ShopTextWidth(_ui, _text) * _ui.textScale(_base)));
}

function PointShop_ShopIcon(_g, _offer, _x, _y, _side, _alpha) {
    var _sprite, _blueprint = false;
    if (_offer.item == "PointShop@point_coin") {
        _sprite = PointShop_CoinSprite();
        _side = 15;
    }
    else {
        var _recipe = PointShop_RecipeRow(variable_struct_get(_offer, "recipe"));
        _blueprint = !is_undefined(_recipe);
        var _id = _blueprint ? _recipe[2] : _offer.item;
        _sprite = variable_global_get("__DB_ITEM")[_id][5];
    }
    PointShop_ShopSprite(_g, _sprite, _x, _y, _side, _alpha, _blueprint);
}

function PointShop_ShopSprite(_g, _sprite, _x, _y, _side, _alpha = 1, _blueprint = false) {
    if (!sprite_exists(_sprite)) return;
    var _w = sprite_get_width(_sprite), _h = sprite_get_height(_sprite);
    var _s = _side * _g.z / max(_w, _h);
    var _cx = _g.x + _x * _g.z + (sprite_get_xoffset(_sprite) - _w * 0.5) * _s;
    var _cy = _g.y + _y * _g.z + (sprite_get_yoffset(_sprite) - _h * 0.5) * _s;
    draw_sprite_ext(_sprite, 0, _cx, _cy, _s, _s, 0, c_white, _alpha);
    if (_blueprint) {
        var _ui = PointShop_ShopState(), _badge = _ui.blueprintBadge;
        _badge(_cx, _cy, _s, _s, 0, c_white, _alpha, _s);
    }
}

function PointShop_ShopStatus(_ui) {
    switch (_ui.result) {
        case "insufficient_points": return PointShop_Text("Not enough points", "积分不足");
        case "delivery_failed": return PointShop_Text("Delivery failed", "交付失败");
        case "unvisited": return PointShop_Text("Visit this island first", "先到达该岛屿");
    }
    return "";
}

function PointShop_DrawShop(_guiX, _guiY) {
    var _ui = PointShop_ShopState();
    if (!_ui.open || PointShop_NativeModal()) return;
    if (PointShop_Chinese()) PointShop_ShopGlyphs(_ui);
    var _g = PointShop_ShopLayout(), _count = array_length(_ui.rows);
    var _oldColour = draw_get_color(), _oldAlpha = draw_get_alpha();
    var _text = make_color_rgb(243, 233, 245), _muted = make_color_rgb(199, 185, 209);
    var _body = make_color_rgb(64, 52, 81), _rail = make_color_rgb(48, 36, 60);
    var _nav = make_color_rgb(57, 43, 72), _field = make_color_rgb(39, 30, 51);
    var _slot = make_color_rgb(81, 68, 99), _locked = make_color_rgb(69, 59, 85);
    var _slotEdge = make_color_rgb(70, 56, 81), _rule = make_color_rgb(100, 84, 114);
    var _active = make_color_rgb(101, 82, 103), _hoverFill = make_color_rgb(96, 81, 117);
    var _gold = make_color_rgb(244, 207, 135);
    var _inset = 10, _inside = _g.bounds[2] - 2 * _inset, _footerTop = 248, _footerY = 267;
    var _gridRight = _g.gridX + _g.columns * (_g.cardW + _g.gap) - _g.gap;
    var _mouseX = (_guiX - _g.x) / _g.z, _mouseY = (_guiY - _g.y) / _g.z;

    // Use the blacksmith's native 9-slice without stretching the corners.
    draw_set_alpha(1);
    draw_set_color(c_white);
    GUI.DrawContainer(_g.x, _g.y, _g.bounds[2] * _g.z, _g.bounds[3] * _g.z, _ui.shopFrame, _g.z, false);
    PointShop_Box(_g, _inset, _inset, _inside, 44 - _inset, _rail);
    PointShop_Box(_g, _inset, 44, _inside, _footerTop - 44, _body);
    PointShop_Box(_g, _inset, _footerTop, _inside, _g.bounds[3] - _inset - _footerTop, _rail);
    PointShop_Box(_g, _inset, 44, _inside, 1, _rule);
    PointShop_Box(_g, _inset, _footerTop, _inside, 1, _rule);
    PointShop_Box(_g, 146, _footerTop + 7, 1, 23, _rule);

    PointShop_Line(_g, 17, 22, PointShop_Text("Point Shop", "积分商店"), make_color_rgb(240, 222, 204), 1.68);
    var _close = _g.close;
    PointShop_Box(_g, _close[0], _close[1], _close[2], _close[3], _rule);
    PointShop_Box(_g, _close[0] + 1, _close[1] + 1, _close[2] - 2, _close[3] - 2,
        PointShop_ShopHit(_mouseX, _mouseY, _close) ? _hoverFill : _nav);
    PointShop_Line(_g, _close[0] + _close[2] * 0.5, 22, "X", _text, 1.13, 5);
    var _search = _g.search, _editing = instance_exists(_ui.editor);
    PointShop_Box(_g, _search[0], _search[1], _search[2], _search[3], _editing ? _gold : _rule);
    PointShop_Box(_g, _search[0] + 1, _search[1] + 1, _search[2] - 2, _search[3] - 2, _field);
    var _queryText = _ui.query == "" && !_editing ? PointShop_Text("Search items", "搜索商品") : _ui.query;
    // The native font parses bracket markup; display literal bracket glyphs for typed input.
    _queryText = string_replace_all(string_replace_all(_queryText, "[", "［"), "]", "］");
    if (_editing) _queryText += "|";
    var _searchScale = 1.1;
    PointShop_Line(_g, _search[0] + 8, 22, PointShop_ShopFit(_queryText, _search[2] - 34, _searchScale),
        _ui.query == "" && !_editing ? _muted : _text, _searchScale);
    if (_ui.query != "") PointShop_Line(_g, _g.clearSearch[0] + 12, 22, "x", _muted, 1.13, 5);

    var _coin = PointShop_CoinSprite();
    var _branches = array_length(_ui.branches);
    var _balance = _branches > 0 ? PointShop_Balance(_ui.branches[_ui.branch].wallet) : 0;
    PointShop_Box(_g, 17, _g.gridY, 123, _g.gridBottom - _g.gridY, _nav);
    for (var _i = 0; _i < min(6, _branches - _ui.menuOffset); _i++) {
        var _j = _ui.menuOffset + _i, _branch = _ui.branches[_j], _tab = PointShop_BranchCard(_g, _i);
        var _current = _j == _ui.branch, _hover = PointShop_ShopHit(_mouseX, _mouseY, _tab);
        if (_current || _hover) PointShop_Box(_g, _tab[0], _tab[1], _tab[2], _tab[3], _current ? _active : _hoverFill);
        if (_current) PointShop_Box(_g, _tab[0], _tab[1], 2, _tab[3], _gold);
        PointShop_ShopSprite(_g, _branch.icon, _tab[0] + 15, _tab[1] + 14, 17);
        var _name = PointShop_ShopLabel(_branch.name);
        var _nameScale = max(0.93, PointShop_FitTextScale(_ui, _name, 89, 1.08));
        PointShop_Line(_g, _tab[0] + 30, _tab[1] + 14, PointShop_ShopFit(_name, 89, _nameScale), _text, _nameScale);
    }
    if (_branches > 6) {
        var _track = _g.gridBottom - _g.gridY, _thumb = max(12, _track * 6 / _branches);
        PointShop_Box(_g, 144, _g.gridY, 2, _track, _nav);
        PointShop_Box(_g, 144, _g.gridY + (_track - _thumb) * _ui.menuOffset / (_branches - 6), 2, _thumb, _rule);
    }
    PointShop_ShopSprite(_g, _coin, 29, _footerY, 10);
    var _balanceText = string(_balance);
    PointShop_Line(_g, 39, _footerY, _balanceText, _gold, PointShop_FitTextScale(_ui, _balanceText, 96, 1.31));
    if (_count == 0) {
        PointShop_Line(_g, (_g.gridX + _gridRight) * 0.5, (_g.gridY + _g.gridBottom) * 0.5, _ui.query == ""
            ? PointShop_Text("No offers", "暂无商品") : PointShop_Text("No matching items", "未找到匹配商品"), _muted, 1.15, 5);
        draw_set_color(_oldColour); draw_set_alpha(_oldAlpha);
        return;
    }
    var _selectedOffer = _ui.rows[_ui.selected];
    var _hovered = undefined;
    for (var _i = 0; _i < min(_count - _ui.offset, _g.visible); _i++) {
        var _entry = PointShop_ShopQuote(_ui.rows[_i + _ui.offset]), _card = PointShop_ShopCard(_g, _i);
        var _x = _card[0], _y = _card[1], _selected = _i + _ui.offset == _ui.selected;
        var _ready = PointShop_GateMet(_entry.gate, _entry.area);
        var _hover = PointShop_ShopHit(_mouseX, _mouseY, _card);
        if (_hover) _hovered = _i + _ui.offset;
        PointShop_Box(_g, _x, _y, _card[2], _card[3], _selected ? _gold : _slotEdge);
        PointShop_Box(_g, _x + 1, _y + 1, _card[2] - 2, _card[3] - 2,
            _selected ? _active : _hover ? _hoverFill : _ready ? _slot : _locked);
        PointShop_ShopIcon(_g, _entry, _x + _card[2] * 0.5, _y + _card[3] * 0.5, 23, _ready ? 1 : 0.48);
    }

    if (_count > _g.visible) {
        var _totalRows = ceil(_count / _g.columns);
        var _shownRows = _g.visible div _g.columns;
        var _track = _g.gridBottom - _g.gridY, _thumb = max(12, _track * _shownRows / _totalRows);
        PointShop_Box(_g, 578, _g.gridY, 3, _track, _nav);
        PointShop_Box(_g, 578, _g.gridY + (_track - _thumb) * (_ui.offset / _g.columns) / (_totalRows - _shownRows), 3, _thumb, _rule);
    }
    var _offer = PointShop_ShopQuote(is_undefined(_hovered) ? _selectedOffer : _ui.rows[_hovered]);
    var _unlocked = PointShop_GateMet(_offer.gate, _offer.area);
    var _detail = is_undefined(_hovered) || _hovered == _ui.selected ? PointShop_ShopStatus(_ui) : "";
    if (!_unlocked) _detail = PointShop_ShopLabel(PointShop_SiteAccessMet(_offer.gate, _offer.area)
        ? _offer.lockLabel : _offer.gate.accessLabel);
    else if (is_undefined(_offer.area)) _detail = PointShop_Text("Visit this island first", "先到达该岛屿");
    if (_detail != "") PointShop_Line(_g, _g.gridX, _footerY, _detail, _muted, PointShop_FitTextScale(_ui, _detail, 305, 1.15));
    var _priceText = string(_offer.price);
    var _priceScale = PointShop_FitTextScale(_ui, _priceText, 72, 1.26);
    var _priceWidth = PointShop_ShopTextWidth(_ui, _priceText) * _ui.textScale(_priceScale);
    PointShop_ShopSprite(_g, _coin, _gridRight - _priceWidth - 10, _footerY, 10);
    PointShop_Line(_g, _gridRight, _footerY, _priceText, _gold, _priceScale, 6);
    if (!is_undefined(_hovered)) {
        var _label = PointShop_ShopItemName(_offer);
        if (_offer.quantity > 1) _label += " x" + string(_offer.quantity);
        var _tipScale = PointShop_FitTextScale(_ui, _label, 552, 1.15);
        var _tooltipW = PointShop_ShopTextWidth(_ui, _label) * _ui.textScale(_tipScale) + 16;
        var _tipX = clamp(_mouseX + 12, 8, 580 - _tooltipW), _tipY = _mouseY + 15;
        PointShop_Box(_g, _tipX, _tipY, _tooltipW, 26, _rule);
        PointShop_Box(_g, _tipX + 1, _tipY + 1, _tooltipW - 2, 24, _field);
        PointShop_Line(_g, _tipX + 8, _tipY + 13, _label, _text, _tipScale);
    }
    draw_set_color(_oldColour);
    draw_set_alpha(_oldAlpha);
}

OnModDrawGUIEnd(function() {
    var _ui = PointShop_ShopState(), _x = device_mouse_x_to_gui(0), _y = device_mouse_y_to_gui(0);
    if (_ui.open) PointShop_DrawShop(_x, _y);
    else if (!PointShop_NativeModal()) PointShop_DrawInventoryPanel(_ui, _x, _y);
});
var _pointHost = instance_find(objMod, 0);
var _pointLayers = variable_instance_get(_pointHost, "OnModDrawGUIEnd");
variable_global_set("__PointShopDrawLayer", _pointLayers[array_length(_pointLayers) - 1]);

function PointShop_RaiseShopLayer() {
    // QoL HUD modules use the same Draw GUI End queue and can be loaded later.
    // Move only our overlay callback, preserving all other layer ordering.
    var _host = instance_find(objMod, 0), _layers = variable_instance_get(_host, "OnModDrawGUIEnd");
    var _last = array_length(_layers) - 1, _modal = variable_global_get("__PointShopDrawLayer");
    if (_layers[_last] == _modal) return;
    for (var _i = 0; _i < _last; _i++) {
        if (_layers[_i] != _modal) continue;
        array_delete(_layers, _i, 1);
        array_push(_layers, _modal);
        variable_instance_set(_host, "OnModDrawGUIEnd", _layers);
        return;
    }
}

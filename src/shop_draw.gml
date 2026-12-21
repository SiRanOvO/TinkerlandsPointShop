function PointShop_Box(_g, _x, _y, _w, _h, _colour) {
    draw_set_color(_colour);
    draw_rectangle(_g.x + _x * _g.z, _g.y + _y * _g.z, _g.x + (_x + _w) * _g.z, _g.y + (_y + _h) * _g.z, false);
}

function PointShop_Line(_g, _x, _y, _text, _colour, _scale = 1, _align = 4) {
    GUI.DrawText(_g.x + _x * _g.z, _g.y + _y * _g.z, _text, _align, _colour, 1, _scale * _g.z);
}

function PointShop_EnsureGlyphs(_text, _fonts) {
    var _ensure = method(undefined, asset_get_index("font_ttf_ensure"));
    _ensure(_text, _fonts.normalString);
}

function PointShop_ShopGlyphs(_ui, _chinese) {
    var _fonts = variable_global_get("__FONTS"), _locale = variable_global_get("__LANG_ENUM");
    if (_ui.locale == _locale && _ui.font == _fonts.normal && _ui.fontName == _fonts.normalString) return;
    if (_chinese) {
        // The traditional atlas needs simplified labels. Include search punctuation in that same update.
        var _fixed = "@SHOP_GLYPHS@";
        if (variable_global_get("__ALL_LANGS__")[_locale] == "chinese_traditional") _fixed += "［］";
        PointShop_EnsureGlyphs(_fixed, _fonts);
    }
    _ui.fontLabels = {};
    _ui.branchLabels = {};
    _ui.widths = {};
    _ui.searchLabel = undefined;
    _ui.font = _fonts.normal; _ui.fontName = _fonts.normalString; _ui.locale = _locale;
}

function PointShop_ShopTextWidth(_ui, _text, _slot = undefined) {
    // Only retain the most recent string for each changing footer or tooltip field.
    if (!is_undefined(_slot)) {
        var _last = variable_struct_get(_ui.widths, _slot);
        if (!is_undefined(_last) && _last.text == _text) return _last.width;
    }
    // Measure the font and scale used by GUI.DrawText, not the raw TTF size.
    var _font = variable_global_get("__FONTS").normalString;
    var _element = _ui.measure("[" + _font + "]" + _text);
    _element.starting_format(_font, c_white);
    var _width = _element.get_width();
    if (!is_undefined(_slot)) variable_struct_set(_ui.widths, _slot, {text: _text, width: _width});
    return _width;
}

function PointShop_ShopFit(_text, _width, _scale, _measured = undefined) {
    var _ui = PointShop_ShopState(), _nativeScale = _ui.textScale(_scale);
    if ((_measured ?? PointShop_ShopTextWidth(_ui, _text)) * _nativeScale <= _width) return _text;
    var _n = string_length(_text);
    while (_n > 0 && PointShop_ShopTextWidth(_ui, string_copy(_text, 1, _n) + "...") * _nativeScale > _width) _n--;
    return string_copy(_text, 1, _n) + "...";
}

function PointShop_FitTextScale(_ui, _text, _width, _base, _measured = undefined) {
    return _base * min(1, _width / max(1, (_measured ?? PointShop_ShopTextWidth(_ui, _text)) * _ui.textScale(_base)));
}

function PointShop_SearchText(_ui, _editing, _chinese, _width, _scale) {
    var _last = _ui.searchLabel, _nativeScale = _ui.textScale(_scale);
    if (is_struct(_last) && _last.query == _ui.query && _last.editing == _editing
        && _last.width == _width && _last.scale == _nativeScale) return _last.text;
    var _text = _ui.query == "" && !_editing ? PointShop_Text("Search items", "搜索商品") : _ui.query;
    // The native font parses bracket markup. Display literal glyphs and measure after preparing them.
    _text = string_replace_all(string_replace_all(_text, "[", "［"), "]", "］");
    if (_chinese && _ui.query != "" && (!is_struct(_last) || _last.query != _ui.query)) {
        var _needed = _text;
        if (string_pos("［", _text) > 0 || string_pos("］", _text) > 0) _needed += "［］";
        PointShop_EnsureGlyphs(_needed, variable_global_get("__FONTS"));
    }
    if (_editing) _text += "|";
    _text = PointShop_ShopFit(_text, _width, _scale);
    _ui.searchLabel = {query: _ui.query, editing: _editing, width: _width, scale: _nativeScale, text: _text};
    return _text;
}

function PointShop_ShopSprite(_g, _sprite, _x, _y, _side, _alpha = 1) {
    if (!sprite_exists(_sprite)) return;
    var _w = sprite_get_width(_sprite), _h = sprite_get_height(_sprite);
    var _s = _side * _g.z / max(_w, _h);
    var _cx = _g.x + _x * _g.z + (sprite_get_xoffset(_sprite) - _w * 0.5) * _s;
    var _cy = _g.y + _y * _g.z + (sprite_get_yoffset(_sprite) - _h * 0.5) * _s;
    draw_sprite_ext(_sprite, 0, _cx, _cy, _s, _s, 0, c_white, _alpha);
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
    var _chinese = PointShop_Chinese();
    PointShop_ShopGlyphs(_ui, _chinese);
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
    var _searchScale = 1.1;
    PointShop_Line(_g, _search[0] + 8, 22, PointShop_SearchText(_ui, _editing, _chinese, _search[2] - 34, _searchScale),
        _ui.query == "" && !_editing ? _muted : _text, _searchScale);
    if (_ui.query != "") PointShop_Line(_g, _g.clearSearch[0] + 12, 22, "x", _muted, 1.13, 5);

    var _coin = PointShop_CoinSprite();
    var _branches = array_length(_ui.branches);
    var _account = PointShop_Account(false);
    var _balance = _branches > 0 ? PointShop_Balance(_ui.branches[_ui.branch].wallet, _account) : 0;
    PointShop_Box(_g, 17, _g.gridY, 123, _g.gridBottom - _g.gridY, _nav);
    var _visibleBranches = min(6, _branches - _ui.menuOffset), _tabScale = undefined;
    var _labelX = _g.x + (_g.tabs[0][0] + 30) * _g.z;
    for (var _i = 0; _i < _visibleBranches; _i++) {
        var _j = _ui.menuOffset + _i, _branch = _ui.branches[_j], _tab = _g.tabs[_i];
        var _current = _j == _ui.branch, _hover = PointShop_ShopHit(_mouseX, _mouseY, _tab);
        if (_current || _hover) PointShop_Box(_g, _tab[0], _tab[1], _tab[2], _tab[3], _current ? _active : _hoverFill);
        if (_current) PointShop_Box(_g, _tab[0], _tab[1], 2, _tab[3], _gold);
        var _mid = _tab[1] + _tab[3] * 0.5;
        PointShop_ShopSprite(_g, _branch.icon, _tab[0] + 15, _mid, 17);
        // Native text scaling must follow the icon, as on the balance HUD.
        if (_i == 0) _tabScale = _ui.textScale(1.08);
        var _name = _branch.name[_chinese ? 1 : 0], _tabLabel = variable_struct_get(_ui.branchLabels, _name);
        if (is_undefined(_tabLabel) || _tabLabel.scale != _tabScale) {
            if (_chinese) PointShop_EnsureGlyphs(_name, variable_global_get("__FONTS"));
            var _nameWidth = PointShop_ShopTextWidth(_ui, _name);
            var _nameScale = max(0.93, PointShop_FitTextScale(_ui, _name, 89, 1.08, _nameWidth));
            _tabLabel = {text: PointShop_ShopFit(_name, 89, _nameScale, _nameWidth), size: _nameScale, scale: _tabScale};
            variable_struct_set(_ui.branchLabels, _name, _tabLabel);
        }
        GUI.DrawText(_labelX, _g.y + _mid * _g.z, _tabLabel.text, 4, _text, 1, _tabLabel.size * _g.z);
    }
    if (_branches > 6) {
        var _track = _g.gridBottom - _g.gridY, _thumb = max(12, _track * 6 / _branches);
        PointShop_Box(_g, 144, _g.gridY, 2, _track, _nav);
        PointShop_Box(_g, 144, _g.gridY + (_track - _thumb) * _ui.menuOffset / (_branches - 6), 2, _thumb, _rule);
    }
    PointShop_ShopSprite(_g, _coin, 29, _footerY, 10);
    var _balanceText = string(_balance);
    var _balanceWidth = PointShop_ShopTextWidth(_ui, _balanceText, "balance");
    PointShop_Line(_g, 39, _footerY, _balanceText, _gold, PointShop_FitTextScale(_ui, _balanceText, 96, 1.31, _balanceWidth));
    if (_count == 0) {
        PointShop_Line(_g, (_g.gridX + _gridRight) * 0.5, (_g.gridY + _g.gridBottom) * 0.5, _ui.query == ""
            ? PointShop_Text("No offers", "暂无商品") : PointShop_Text("No matching items", "未找到匹配商品"), _muted, 1.15, 5);
        draw_set_color(_oldColour); draw_set_alpha(_oldAlpha);
        return;
    }
    var _offer = undefined, _unlocked = false;
    var _visibleCards = min(_count - _ui.offset, _g.visible);
    var _hit = PointShop_CardAt(_g, _mouseX, _mouseY, _visibleCards);
    var _selectedCell = _ui.selected - _ui.offset;
    var _focus = _hit >= 0 ? _hit : _selectedCell;
    var _items = variable_global_get("__DB_ITEM"), _badge = _ui.blueprintBadge;
    var _itemSide = 23 * _g.z, _coinSide = 15 * _g.z;
    // Share each boss check for one draw, including when a fight ends with the shop open.
    var _checks = {}, _rows = _ui.rows, _first = _ui.offset, _cells = _g.cells;
    for (var _i = 0; _i < _visibleCards; _i++) {
        var _entry = _rows[_i + _first], _cell = _cells[_i];
        if (variable_struct_exists(_entry, "alternates")) _entry = PointShop_ShopQuote(_entry, _account);
        var _selected = _i == _selectedCell;
        var _ready = true;
        if (!is_undefined(_entry.gate)) {
            var _key = _entry.drawGate;
            _ready = variable_struct_get(_checks, _key);
            if (is_undefined(_ready)) {
                _ready = PointShop_GateMet(_entry.gate, _account);
                variable_struct_set(_checks, _key, _ready);
            }
        }
        if (_i == _focus) {
            _offer = _entry; _unlocked = _ready;
        }
        draw_set_color(_selected ? _gold : _slotEdge);
        draw_rectangle(_cell.left, _cell.top, _cell.right, _cell.bottom, false);
        draw_set_color(_selected ? _active : _hit == _i ? _hoverFill : _ready ? _slot : _locked);
        draw_rectangle(_cell.innerLeft, _cell.innerTop, _cell.innerRight, _cell.innerBottom, false);
        var _isCoin = _entry.item == "PointShop@point_coin";
        var _recipe = _isCoin || is_undefined(_entry.recipe) ? undefined : PointShop_RecipeRow(_entry.recipe);
        var _blueprint = !is_undefined(_recipe);
        var _sprite = _isCoin ? _coin : _items[_blueprint ? _recipe[2] : _entry.item][5];
        if (!sprite_exists(_sprite)) continue;
        var _w = sprite_get_width(_sprite), _h = sprite_get_height(_sprite);
        var _s = (_isCoin ? _coinSide : _itemSide) / max(_w, _h), _alpha = _ready ? 1 : 0.48;
        // Only the cell centre is fixed. A mod can change the sprite or its origin while the shop is open.
        var _cx = _cell.cx + (sprite_get_xoffset(_sprite) - _w * 0.5) * _s;
        var _cy = _cell.cy + (sprite_get_yoffset(_sprite) - _h * 0.5) * _s;
        draw_sprite_ext(_sprite, 0, _cx, _cy, _s, _s, 0, c_white, _alpha);
        if (_blueprint) _badge(_cx, _cy, _s, _s, 0, c_white, _alpha, _s);
    }

    if (_count > _g.visible) {
        var _totalRows = ceil(_count / _g.columns);
        var _shownRows = _g.visible div _g.columns;
        var _track = _g.gridBottom - _g.gridY, _thumb = max(12, _track * _shownRows / _totalRows);
        PointShop_Box(_g, 578, _g.gridY, 3, _track, _nav);
        PointShop_Box(_g, 578, _g.gridY + (_track - _thumb) * (_ui.offset / _g.columns) / (_totalRows - _shownRows), 3, _thumb, _rule);
    }
    // The selection may be scrolled off the rack. Otherwise use the quote already drawn above.
    if (is_undefined(_offer)) {
        _offer = PointShop_ShopQuote(_ui.rows[_ui.selected], _account);
        _unlocked = PointShop_GateMet(_offer.gate, _account);
    }
    var _detail = _focus == _selectedCell ? PointShop_ShopStatus(_ui) : "";
    if (!_unlocked && variable_struct_exists(_offer, "bossName")) {
        var _boss = variable_global_get("__DB_MOB")[_offer.bossName];
        _detail = PointShop_Text("Defeat ", "击败") + _boss[variable_global_get("__STR_E_MOB_DATA").name];
        if (_chinese && !variable_struct_exists(_ui.fontLabels, _detail)) {
            PointShop_EnsureGlyphs(_detail, variable_global_get("__FONTS"));
            variable_struct_set(_ui.fontLabels, _detail, true);
        }
    } else if (!_unlocked) _detail = PointShop_ShopLabel(_offer.lockLabel);
    else if (is_undefined(_offer.area)) _detail = PointShop_Text("Visit this island first", "先到达该岛屿");
    if (_detail != "") {
        var _detailWidth = PointShop_ShopTextWidth(_ui, _detail, "detail");
        PointShop_Line(_g, _g.gridX, _footerY, _detail, _muted, PointShop_FitTextScale(_ui, _detail, 305, 1.15, _detailWidth));
    }
    var _priceText = string(_offer.price);
    var _priceMeasure = PointShop_ShopTextWidth(_ui, _priceText, "price");
    var _priceScale = PointShop_FitTextScale(_ui, _priceText, 72, 1.26, _priceMeasure);
    var _priceWidth = _priceMeasure * _ui.textScale(_priceScale);
    PointShop_ShopSprite(_g, _coin, _gridRight - _priceWidth - 10, _footerY, 10);
    PointShop_Line(_g, _gridRight, _footerY, _priceText, _gold, _priceScale, 6);
    if (_hit >= 0) {
        var _label = PointShop_ShopItemName(_offer);
        if (_offer.quantity > 1) _label += " x" + string(_offer.quantity);
        if (_chinese && !variable_struct_exists(_ui.fontLabels, _label)) {
            PointShop_EnsureGlyphs(_label, variable_global_get("__FONTS"));
            variable_struct_set(_ui.fontLabels, _label, true);
        }
        var _tipMeasure = PointShop_ShopTextWidth(_ui, _label, "tip");
        var _tipScale = PointShop_FitTextScale(_ui, _label, 552, 1.15, _tipMeasure);
        var _tooltipW = _tipMeasure * _ui.textScale(_tipScale) + 16;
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

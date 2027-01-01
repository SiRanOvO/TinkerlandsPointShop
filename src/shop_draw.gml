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
    if (!is_undefined(_ui.otherShops)) _ui.otherShops.fontLabels = {};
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

function PointShop_ShopSprite(_g, _sprite, _x, _y, _side, _alpha = 1, _badge = undefined) {
    if (!sprite_exists(_sprite)) return;
    var _w = sprite_get_width(_sprite), _h = sprite_get_height(_sprite);
    var _s = _side * _g.z / max(_w, _h);
    var _cx = _g.x + _x * _g.z + (sprite_get_xoffset(_sprite) - _w * 0.5) * _s;
    var _cy = _g.y + _y * _g.z + (sprite_get_yoffset(_sprite) - _h * 0.5) * _s;
    draw_sprite_ext(_sprite, 0, _cx, _cy, _s, _s, 0, c_white, _alpha);
    if (!is_undefined(_badge)) _badge(_cx, _cy, _s, _s, 0, c_white, _alpha, _s);
}

function PointShop_ShopStatus(_ui) {
    switch (_ui.result) {
        case "insufficient_points": return PointShop_Text("Not enough points", "积分不足");
        case "delivery_failed": return PointShop_Text("Delivery failed", "交付失败");
        case "unvisited": return PointShop_Text("Visit this island first", "先到达该岛屿");
    }
    return "";
}

function PointShop_OfferDetail(_ui, _offer, _unlocked, _chinese, _status) {
    if (_unlocked) {
        if (is_undefined(_offer.area)) return PointShop_Text("Visit this island first", "先到达该岛屿");
        return _status;
    }
    if (!variable_struct_exists(_offer.gate, "bossName")) return PointShop_ShopLabel(_offer.lockLabel);
    var _boss = variable_global_get("__DB_MOB")[_offer.gate.bossName];
    var _detail = PointShop_Text("Defeat ", "击败") + _boss[variable_global_get("__STR_E_MOB_DATA").name];
    if (_chinese) PointShop_EnsureLabel(_ui, _detail);
    return _detail;
}

function PointShop_EnsureLabel(_ui, _label) {
    if (variable_struct_exists(_ui.fontLabels, _label)) return;
    PointShop_EnsureGlyphs(_label, variable_global_get("__FONTS"));
    variable_struct_set(_ui.fontLabels, _label, true);
}

function PointShop_DrawShop(_guiX, _guiY) {
    var _ui = PointShop_ShopState();
    if (!_ui.open || PointShop_NativeModal()) return;
    var _chinese = PointShop_Chinese();
    PointShop_ShopGlyphs(_ui, _chinese);
    var _g = PointShop_ShopLayout(), _count = array_length(_ui.rows);
    var _oldColour = draw_get_color(), _oldAlpha = draw_get_alpha();
    var _filter = gpu_get_tex_filter();
    if (!_g.prepared) {
        PointShop_PrepareShopArt(_ui, _g);
        _g.prepared = true;
    }
    var _skin = _ui.skin, _footerY = 266, _gridRight = 565;
    var _mouseX = (_guiX - _g.x) / _g.z, _mouseY = (_guiY - _g.y) / _g.z;
    draw_set_alpha(1);
    draw_set_color(c_white);
    PointShop_DrawShell(_g, _ui, _mouseX, _mouseY, _chinese, _count == 0);

    var _coin = PointShop_CoinSprite();
    var _branches = array_length(_ui.branches);
    var _account = PointShop_Account(false);
    var _balance = _branches > 0 ? PointShop_Balance(_ui.branches[_ui.branch].wallet, _account) : 0;
    var _visibleBranches = min(6, _branches - _ui.menuOffset), _tabScale = undefined;
    var _labelX = _g.x + (_g.tabs[0][0] + 32) * _g.z;
    for (var _i = 0; _i < _visibleBranches; _i++) {
        var _j = _ui.menuOffset + _i, _branch = _ui.branches[_j], _tab = _g.tabs[_i];
        var _current = _j == _ui.branch, _hover = PointShop_ShopHit(_mouseX, _mouseY, _tab);
        if (_current || _hover) PointShop_Fill(_g, 16, _tab[1], 122, _tab[3], _current ? _skin.active : _skin.hover);
        if (_current) PointShop_Fill(_g, 16, _tab[1], 3, _tab[3], _skin.accent);
        var _mid = _tab[1] + _tab[3] * 0.5;
        PointShop_ShopSprite(_g, _branch.icon, _tab[0] + 16, _mid, 19);
        // Native text scaling must follow the icon, as on the balance HUD.
        if (_i == 0) _tabScale = _ui.textScale(1.26);
        var _name = _branch.name[_chinese ? 1 : 0], _tabLabel = variable_struct_get(_ui.branchLabels, _name);
        if (is_undefined(_tabLabel) || _tabLabel.scale != _tabScale) {
            if (_chinese) PointShop_EnsureGlyphs(_name, variable_global_get("__FONTS"));
            var _nameWidth = PointShop_ShopTextWidth(_ui, _name);
            var _nameScale = max(0.93, PointShop_FitTextScale(_ui, _name, 89, 1.26, _nameWidth));
            _tabLabel = {text: PointShop_ShopFit(_name, 89, _nameScale, _nameWidth), size: _nameScale, scale: _tabScale};
            variable_struct_set(_ui.branchLabels, _name, _tabLabel);
        }
        GUI.DrawText(_labelX, _g.y + _mid * _g.z, _tabLabel.text, 4, _current ? _skin.accent : _skin.text, 1, _tabLabel.size * _g.z);
    }
    if (_branches > 6)
        PointShop_DrawBar(_g, _skin, 141, _g.gridY, _g.gridBottom - _g.gridY, 6, _branches, _ui.menuOffset);
    var _balanceText = string(_balance);
    var _balanceWidth = PointShop_ShopTextWidth(_ui, _balanceText, "balance");
    var _balanceScale = PointShop_FitTextScale(_ui, _balanceText, 85, 1.45, _balanceWidth);
    var _left = 79 - (_balanceWidth * _ui.textScale(_balanceScale) + 21) / 2;
    gpu_set_tex_filter(false);
    PointShop_ShopSprite(_g, _coin, _left + 8, _footerY, 14);
    PointShop_Line(_g, _left + 21, _footerY, _balanceText, _skin.gold, _balanceScale);
    if (_count == 0) {
        PointShop_DrawSearch(_ui, _g, _mouseX, _mouseY, _account, _chinese, _coin);
        gpu_set_tex_filter(_filter);
        draw_set_color(_oldColour); draw_set_alpha(_oldAlpha);
        return;
    }
    var _offer = undefined, _unlocked = false;
    var _visibleCards = min(_count - _ui.offset, _g.visible);
    var _hit = PointShop_CardAt(_g, _mouseX, _mouseY, _visibleCards);
    var _selectedCell = _ui.selected - _ui.offset;
    var _focus = _hit >= 0 ? _hit : _selectedCell;
    var _items = variable_global_get("__DB_ITEM"), _badge = _ui.blueprintBadge;
    var _itemSide = 27 * _g.z, _coinSide = 15 * _g.z;
    // Share each boss check for one draw, including when a fight ends with the shop open.
    var _checks = {}, _rows = _ui.rows, _first = _ui.offset, _cells = _g.cells;
    for (var _i = 0; _i < _visibleCards; _i++) {
        var _entry = _rows[_i + _first], _cell = _cells[_i];
        if (variable_struct_exists(_entry, "alternates")) _entry = PointShop_ShopQuote(_entry, _account);
        var _selected = _i == _selectedCell;
        var _ready = true;
        if (!is_undefined(_entry.gate)) {
            var _key = _entry.gate.drawGate;
            _ready = variable_struct_get(_checks, _key);
            if (is_undefined(_ready)) {
                _ready = PointShop_GateMet(_entry.gate, _account);
                variable_struct_set(_checks, _key, _ready);
            }
        }
        if (_i == _focus) {
            _offer = _entry; _unlocked = _ready;
        }
        var _frame = _ready ? 1 : 0;
        if (_selected || _hit == _i) {
            PointShop_FramePixels(_g, _cell.left, _cell.top, _cell.left+_g.side, _cell.top+_g.side,
                _selected ? _skin.shadow : _skin.rim, _selected ? _skin.gold : _skin.text, _g.pen);
            _frame = 2;
        }
        draw_sprite_stretched_ext(_skin.slots, _frame, _cell.x0, _cell.y0, _g.side/_g.px, _g.side/_g.py, c_white, 1);
        var _isCoin = _entry.item == "PointShop@point_coin";
        var _recipe = _isCoin || is_undefined(_entry.recipe) ? undefined : PointShop_RecipeRow(_entry.recipe);
        var _blueprint = !is_undefined(_recipe);
        var _sprite = _isCoin ? _coin : _items[_blueprint ? _recipe[2] : _entry.item][5];
        if (!sprite_exists(_sprite)) continue;
        var _w = sprite_get_width(_sprite), _h = sprite_get_height(_sprite);
        var _s = (_isCoin ? _coinSide : _itemSide) / max(_w, _h), _alpha = _ready ? 1 : 0.52;
        // Only the cell centre is fixed. A mod can change the sprite or its origin while the shop is open.
        var _cx = _cell.cx + (sprite_get_xoffset(_sprite) - _w * 0.5) * _s;
        var _cy = _cell.cy + (sprite_get_yoffset(_sprite) - _h * 0.5) * _s;
        draw_sprite_ext(_sprite, 0, _cx, _cy, _s, _s, 0, c_white, _alpha);
        if (_blueprint) _badge(_cx, _cy, _s, _s, 0, c_white, _alpha, _s);
    }

    if (_count > _g.visible) {
        var _totalRows = ceil(_count / _g.columns);
        var _shownRows = _g.visible div _g.columns;
        PointShop_DrawBar(_g, _skin, 570, _g.gridY, _g.gridBottom - _g.gridY,
            _shownRows, _totalRows, _ui.offset / _g.columns);
    }
    // The selection may be scrolled off the rack. Otherwise use the quote already drawn above.
    if (is_undefined(_offer)) {
        _offer = PointShop_ShopQuote(_ui.rows[_ui.selected], _account);
        _unlocked = PointShop_GateMet(_offer.gate, _account);
    }
    var _status = _focus == _selectedCell ? PointShop_ShopStatus(_ui) : "";
    var _detail = PointShop_OfferDetail(_ui, _offer, _unlocked, _chinese, _status);
    var _priceText = string(_offer.price);
    var _priceMeasure = PointShop_ShopTextWidth(_ui, _priceText, "price");
    var _priceScale = PointShop_FitTextScale(_ui, _priceText, 65, 1.45, _priceMeasure);
    var _coinX = _gridRight - _priceMeasure * _ui.textScale(_priceScale) - 12;
    if (_detail != "") {
        var _detailWidth = PointShop_ShopTextWidth(_ui, _detail, "detail");
        PointShop_Line(_g, 163, _footerY, _detail, _skin.accent,
            PointShop_FitTextScale(_ui, _detail, _coinX - 180, 1.26, _detailWidth));
    }
    gpu_set_tex_filter(false);
    PointShop_ShopSprite(_g, _coin, _coinX, _footerY, 14);
    PointShop_Line(_g, _gridRight, _footerY, _priceText, _skin.gold, _priceScale, 6);
    if (_hit >= 0) {
        var _label = PointShop_ShopItemName(_offer);
        if (_offer.quantity > 1) _label += " x" + string(_offer.quantity);
        if (_chinese) PointShop_EnsureLabel(_ui, _label);
        var _tipMeasure = PointShop_ShopTextWidth(_ui, _label, "tip");
        var _tipScale = PointShop_FitTextScale(_ui, _label, 552, 1.15, _tipMeasure);
        var _tooltipW = _tipMeasure * _ui.textScale(_tipScale) + 16;
        var _tipX = clamp(_mouseX + 12, 8, 580 - _tooltipW);
        var _tipY = _mouseY + 44 > 247 ? _mouseY - 37 : _mouseY + 15;
        PointShop_Inset(_g, _tipX, _tipY, _tooltipW, 26, _skin.rule, _skin.field);
        PointShop_Line(_g, _tipX + 8, _tipY + 13, _label, _skin.text, _tipScale);
    }
    gpu_set_tex_filter(_filter);
    draw_set_color(_oldColour);
    draw_set_alpha(_oldAlpha);
}

OnModDrawGUIEnd(function() {
    // Chests and later pickups can introduce legacy data after the load scan.
    // The native HUD paints the queued description after mod GUI callbacks.
    var _tip = variable_global_get("__CONTAINER_SURFACE_ITEM_QUEUE");
    if (is_struct(_tip) && is_struct(variable_struct_get(_tip, "itemData")))
        PointShop_RestoreBlueprint(_tip.itemID, _tip.itemData);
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

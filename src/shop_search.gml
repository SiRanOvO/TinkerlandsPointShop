function PointShop_SearchPinyin(_query) {
    if (!PointShop_Chinese() || string_byte_length(_query) != string_length(_query)) return "";
    return string_replace_all(_query, " ", "");
}

// Both views match the live display name. Only local typing warms the existing
// pinyin cache. A one-off lookup never pre-indexes the other shops.
function PointShop_MatchRows(_ui, _query, _pinyinQuery, _rows, _matches, _start, _end, _remember) {
    var _items = variable_global_get("__DB_ITEM"), _names = _ui.pinyinNames, _data = undefined;
    var _usePinyin = _pinyinQuery != "";
    repeat (_end - _start) {
        var _offer = _rows[_start];
        _start += 1;
        // Match what the player sees, including localized blueprint and mob names.
        var _name;
        if (_offer.item == "PointShop@point_coin" || !is_undefined(_offer.recipe)) {
            _name = PointShop_ShopItemName(_offer);
        } else {
            _name = _items[_offer.item][2];
            if (string_pos("{$refMob}", _name) != 0) _name = PointShop_ShopItemName(_offer);
        }
        if (string_pos(_query, string_lower(_name)) > 0) {
            array_push(_matches, _offer);
        } else if (_usePinyin) {
            var _pinyin = variable_struct_get(_names, _name);
            if (is_undefined(_pinyin)) {
                if (is_undefined(_data)) _data = PointShop_PinyinData();
                _pinyin = PointShop_Pinyin(_name, _data);
                if (_remember) variable_struct_set(_names, _name, _pinyin);
            }
            if (string_pos(_pinyinQuery, _pinyin) > 0) array_push(_matches, _offer);
        }
    }
}

function PointShop_FilterShop(_ui) {
    _ui.otherShops = undefined;
    var _rows = _ui.branches[_ui.branch].rows, _query = string_lower(string_trim(_ui.query));
    if (_query == "") _ui.rows = _rows;
    else {
        _ui.rows = [];
        PointShop_MatchRows(_ui, _query, PointShop_SearchPinyin(_query), _rows, _ui.rows, 0, array_length(_rows), true);
    }
    _ui.selected = 0; _ui.offset = 0; _ui.result = "";
}

function PointShop_SetShopQuery(_ui, _query) {
    if (_ui.query == _query) return;
    _ui.query = _query;
    if (array_length(_ui.branches) > 0) PointShop_FilterShop(_ui);
}

function PointShop_StartShopSearch(_ui) {
    // Never replace a native or other mod's active text editor.
    if (instance_exists(objGUITextInput)) return;
    create_text_input(_ui.query, function(_data) {
        var _shop = PointShop_ShopState();
        PointShop_SetShopQuery(_shop, _data.text);
        _shop.editor = noone;
        _shop.searchRelease = true;
    });
    var _editor = instance_find(objGUITextInput, 0);
    if (!instance_exists(_editor)) return;
    _editor.visible = false;
    _editor.maxLength = 64;
    _ui.editor = _editor;
}

function PointShop_EndShopSearch(_ui) {
    if (!instance_exists(_ui.editor)) return;
    PointShop_SetShopQuery(_ui, _ui.editor.text);
    instance_destroy(_ui.editor);
    _ui.editor = noone;
    _ui.searchRelease = true;
}

// Only the empty shelf can launch a lookup. Keep purchase rows empty until
// an independent click has navigated to the selected branch.
function PointShop_FindShops(_ui, _g, _x, _y) {
    if (_ui.query == "" || !is_undefined(_ui.otherShops) || array_length(_ui.branches) < 2
        || !PointShop_ShopHit(_x, _y, _g.findShops)) return false;
    if (instance_exists(_ui.editor)) {
        if (variable_global_exists("__IME_TYPING") && variable_global_get("__IME_TYPING")) return true;
        PointShop_EndShopSearch(_ui);
        if (array_length(_ui.rows) > 0) return true;
    }
    var _query = string_lower(string_trim(_ui.query));
    _ui.otherShops = {query:_query, pinyin:PointShop_SearchPinyin(_query), branch:0, cursor:0, matches:[], offset:0,
        fontLabels:{}};
    return true;
}

function PointShop_ScanShops(_ui, _job) {
    var _deadline = get_timer() + 1500;
    while (_job.branch < array_length(_ui.branches)) {
        if (_job.branch == _ui.branch) { _job.branch++; continue; }
        var _rows = _ui.branches[_job.branch].rows;
        var _end = min(_job.cursor + 8, array_length(_rows));
        PointShop_MatchRows(_ui, _job.query, _job.pinyin, _rows, _job.matches, _job.cursor, _end, false);
        _job.cursor = _end;
        if (_end == array_length(_rows)) { _job.branch++; _job.cursor = 0; }
        if (get_timer() >= _deadline) return;
    }
}

// The five result rows share the sidebar's spacing, below a column header.
function PointShop_ResultAt(_g, _x, _y, _count) {
    if (_x < _g.gridX || _x >= 575) return -1;
    for (var _i = 0; _i < min(5, _count); _i++) {
        var _tab = _g.tabs[_i + 1];
        if (_y >= _tab[1] && _y < _tab[1] + _tab[3]) return _i;
    }
    return -1;
}

function PointShop_HandleResults(_ui, _g, _x, _y, _pressed, _wheel) {
    var _job = _ui.otherShops;
    if (_x < _g.gridX || _x >= 575 || _y < _g.gridY || _y >= _g.gridBottom) return;
    var _count = array_length(_job.matches);
    _job.offset = clamp(_job.offset + _wheel, 0, max(0, _count - 5));
    if (!_pressed) return;
    var _hit = PointShop_ResultAt(_g, _x, _y, _count - _job.offset);
    if (_hit < 0) return;
    var _offer = _job.matches[_job.offset + _hit];
    for (var _i = 0; _i < array_length(_ui.branches); _i++) {
        if (_ui.branches[_i].key != _offer.branchKey) continue;
        PointShop_SelectBranch(_ui, _i);
        var _at = array_get_index(_ui.rows, _offer);
        if (_at > 0) {
            _ui.selected = _at;
            _ui.offset = max(0, ((_at div _g.columns) + 1) * _g.columns - _g.visible);
        }
        return;
    }
}

// Measure and draw plain table cells with the active game font. A page of names
// and prices does not need a separate rich text layout for every distinct value.
function PointShop_ResultText(_g, _x, _y, _text, _colour, _width, _scale, _right = false) {
    var _measured = max(1, string_width(_text));
    var _size = min(_scale, _width * _g.z / _measured);
    var _left = round(_g.x + _x * _g.z - (_right ? _measured * _size : 0));
    var _mid = round(_g.y + _y * _g.z);
    draw_set_color(c_black);
    draw_text_transformed(_left + 1, _mid + 1, _text, _size, _size, 0);
    draw_set_color(_colour);
    draw_text_transformed(_left, _mid, _text, _size, _size, 0);
}

function PointShop_DrawSearch(_ui, _g, _x, _y, _account, _chinese, _coin) {
    var _skin = _ui.skin;
    var _text = _skin.text, _muted = _skin.muted, _gold = _skin.gold;
    var _job = _ui.otherShops, _button = _g.findShops;
    var _center = _button[0] + _button[2] / 2;
    if (_ui.query == "" || array_length(_ui.branches) < 2) {
        var _message = _ui.query == "" ? PointShop_Text("No offers", "暂无商品") : PointShop_Text("No matching items", "未找到匹配商品");
        PointShop_Line(_g, _center, 148, _message, _muted, 1.15, 5);
        return;
    }
    if (is_undefined(_job)) {
        var _over = PointShop_ShopHit(_x, _y, _button);
        PointShop_Line(_g, _center, 128, PointShop_Text("No matches in this shop", "本店未找到匹配商品"), _muted, 1.15, 5);
        PointShop_Inset(_g, _button[0], _button[1], _button[2], _button[3],
            _over ? _gold : _skin.rule, _over ? _skin.hover : _skin.slot);
        PointShop_Line(_g, _center, _button[1] + _button[3] / 2,
            PointShop_Text("Search other shops", "查其他分店"), _gold, 1.15, 5);
        return;
    }
    var _count = array_length(_job.matches);
    if (_job.branch < array_length(_ui.branches) || _count == 0) {
        var _message = _job.branch < array_length(_ui.branches) ? PointShop_Text("Searching...", "查找中...")
            : PointShop_Text("No matches in any shop", "所有分店均无匹配商品");
        PointShop_Line(_g, _center, 148, _message, _muted, 1.15, 5);
        return;
    }
    var _font = draw_get_font(), _horizontal = draw_get_halign(), _vertical = draw_get_valign();
    var _filter = gpu_get_tex_filter();
    gpu_set_tex_filter(false);
    draw_set_font(_ui.font);
    draw_set_halign(fa_left);
    draw_set_valign(fa_middle);
    var _header = _g.tabs[0][1] + 13, _scale = _ui.textScale(_g.z * 1.24);
    PointShop_ResultText(_g, 163, _header, PointShop_Text("Item", "商品"), _muted, 160, _scale);
    PointShop_ResultText(_g, 335, _header, PointShop_Text("Shop", "分店"), _muted, 101, _scale);
    PointShop_ResultText(_g, 443, _header, PointShop_Text("Status", "状态"), _muted, 69, _scale);
    PointShop_ResultText(_g, 567, _header, PointShop_Text("Price", "价格"), _muted, 48, _scale, true);
    var _visible = min(5, _count - _job.offset), _hit = PointShop_ResultAt(_g, _x, _y, _visible);
    var _items = variable_global_get("__DB_ITEM");
    for (var _i = 0; _i < _visible; _i++) {
        var _tab = _g.tabs[_i + 1], _mid = _tab[1] + _tab[3] / 2;
        var _offer = PointShop_ShopQuote(_job.matches[_job.offset + _i], _account);
        var _unlocked = PointShop_GateMet(_offer.gate, _account), _visited = !is_undefined(_offer.area);
        var _name = PointShop_ShopItemName(_offer), _branch = _offer.areaName[_chinese ? 1 : 0];
        if (_chinese) {
            PointShop_EnsureLabel(_job, _name);
            PointShop_EnsureLabel(_job, _branch);
        }
        var _status, _available = false;
        if (!_visited) _status = PointShop_Text("Unvisited", "未到访");
        else if (!_unlocked) _status = PointShop_Text("Locked", "未解锁");
        else if (PointShop_Balance(_offer.area, _account) < _offer.price) _status = PointShop_Text("Need points", "积分不足");
        else { _status = PointShop_Text("Available", "可兑换"); _available = true; }
        var _tone = (_i mod 2) == 0 ? _skin.slot : _skin.nav;
        PointShop_Fill(_g, _g.gridX, _tab[1], 418, _tab[3], _i == _hit ? _skin.hover : _tone);
        if (_i == _hit) PointShop_Fill(_g, _g.gridX, _tab[1], 2, _tab[3], _skin.accent);
        var _isCoin = _offer.item == "PointShop@point_coin";
        var _recipe = _isCoin || is_undefined(_offer.recipe) ? undefined : PointShop_RecipeRow(_offer.recipe);
        var _sprite = _isCoin ? _coin : _items[is_undefined(_recipe) ? _offer.item : _recipe[2]][5];
        PointShop_ShopSprite(_g, _sprite, 170, _mid, _isCoin ? 13 : 18, _unlocked ? 1 : 0.48,
            is_undefined(_recipe) ? undefined : _ui.blueprintBadge);
        if (_offer.quantity > 1) _name += " x" + string(_offer.quantity);
        PointShop_ResultText(_g, 186, _mid, _name, _text, 142, _scale);
        PointShop_ResultText(_g, 335, _mid, _branch, _text, 101, _scale);
        PointShop_ResultText(_g, 443, _mid, _status, _available ? _skin.ready : _muted, 69, _scale);
        PointShop_ShopSprite(_g, _coin, 524, _mid, 10);
        PointShop_ResultText(_g, 567, _mid, string(_offer.price), _gold, 35, _scale, true);
        if (!_unlocked && (_i == _hit || (_hit < 0 && _count == 1))) {
            var _detail = PointShop_OfferDetail(_job, _offer, false, _chinese, "");
            PointShop_ResultText(_g, _g.gridX, 267, _detail, _muted, 413, _scale);
        }
    }
    gpu_set_tex_filter(_filter);
    draw_set_font(_font);
    draw_set_halign(_horizontal);
    draw_set_valign(_vertical);
    if (_count > _visible) {
        var _top = _g.tabs[1][1], _track = _g.gridBottom - _top;
        PointShop_DrawBar(_g, _skin, 570, _top, _track, _visible, _count, _job.offset);
    }
}

function PointShop_Chinese() {
    var _language = variable_global_get("__ALL_LANGS__")[variable_global_get("__LANG_ENUM")];
    return _language == "chinese_simplified" || _language == "chinese_traditional";
}

function PointShop_Text(_english, _chinese) { return PointShop_Chinese() ? _chinese : _english; }

function PointShop_ShopState() { return variable_global_get("__PointShopUi"); }

function PointShop_OrderBranchRows(_rows) {
    var _items = variable_global_get("__DB_ITEM");
    var _weapons = [], _accessories = [], _usable = [], _head = [], _body = [], _legs = [], _other = [], _coins = [];
    for (var _i = 0; _i < array_length(_rows); _i++) {
        var _offer = _rows[_i];
        if (_offer.item == "PointShop@point_coin") { array_push(_coins, _offer); continue; }
        var _recipe = is_undefined(_offer.recipe) ? undefined : PointShop_RecipeRow(_offer.recipe);
        var _item = _items[is_undefined(_recipe) ? _offer.item : _recipe[2]];
        switch (_item[E_ITEM_DATA.type]) {
            case "Weapon": array_push(_weapons, _offer); break;
            case "Accesory": array_push(_accessories, _offer); break;
            case "Usable": case "Summon": array_push(_usable, _offer); break;
            case "Head": array_push(_head, _offer); break;
            case "Body": array_push(_body, _offer); break;
            case "Legs": array_push(_legs, _offer); break;
            default:
                if (_item[E_ITEM_DATA.consumable] == true) array_push(_usable, _offer);
                else array_push(_other, _offer);
        }
    }
    return array_concat(_weapons, _accessories, _usable, _head, _body, _legs, _other, _coins);
}

function PointShop_SetOffers(_rows) {
    var _ui = PointShop_ShopState(), _branchIndex = {}, _home = 0;
    var _previous = _ui.world == PointShop_WorldToken(false) ? _ui.branchKey : "";
    var _keep = -1, _here = PointShop_AreaKey();
    _ui.world = PointShop_WorldToken(false);
    _ui.branches = [];
    _ui.menuOffset = 0;
    for (var _i = 0; _i < array_length(_rows); _i++) {
        var _offer = _rows[_i], _key = _offer.branchKey;
        var _branch = variable_struct_get(_branchIndex, _key);
        if (is_undefined(_branch)) {
            var _index = array_length(_ui.branches);
            _branch = {key: _key, area: _offer.area, wallet: PointShop_IslandTypeKey(_offer.island),
                name: _offer.areaName, icon: PointShop_BranchIcon(_offer), rows: []};
            array_push(_ui.branches, _branch);
            variable_struct_set(_branchIndex, _key, _branch);
            if (_branch.wallet == _here) _home = _index;
            if (_key == _previous) _keep = _index;
        }
        array_push(_branch.rows, _offer);
    }
    if (array_length(_ui.branches) == 0) {
        _ui.rows = [];
        _ui.branchKey = "";
        return;
    }
    for (var _i = 0; _i < array_length(_ui.branches); _i++) {
        var _branch = _ui.branches[_i];
        _branch.rows = PointShop_OrderBranchRows(_branch.rows);
    }
    PointShop_SelectBranch(_ui, _keep >= 0 ? _keep : _home);
}

function PointShop_BranchIcon(_offer) {
    if (_offer.island == 0) {
        return variable_global_get("__DB_BIOME")[2][variable_global_get("__STR_E_BIOME_DATA").icon];
    }
    var _row = variable_global_get("__DB_ISLAND")[_offer.island];
    return _row[variable_global_get("__STR_E_ISLAND_DATA").icon];
}

function PointShop_SelectBranch(_ui, _index) {
    var _branch = _ui.branches[_index];
    _ui.branch = _index;
    _ui.branchKey = _branch.key;
    PointShop_FilterShop(_ui);
    _ui.menuOffset = clamp(_ui.menuOffset, max(0, _index - 5), _index);
}

function PointShop_FilterShop(_ui) {
    var _branch = _ui.branches[_ui.branch], _query = string_lower(string_trim(_ui.query));
    if (_query == "") _ui.rows = _branch.rows;
    else {
        var _matches = [], _pinyinQuery = "", _data = undefined;
        var _items = variable_global_get("__DB_ITEM"), _names = _ui.pinyinNames;
        if (PointShop_Chinese() && string_byte_length(_query) == string_length(_query))
            _pinyinQuery = string_replace_all(_query, " ", "");
        for (var _i = 0; _i < array_length(_branch.rows); _i++) {
            var _offer = _branch.rows[_i];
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
            } else if (_pinyinQuery != "") {
                var _pinyin = variable_struct_get(_names, _name);
                if (is_undefined(_pinyin)) {
                    if (is_undefined(_data)) _data = PointShop_PinyinData();
                    _pinyin = PointShop_Pinyin(_name, _data);
                    variable_struct_set(_names, _name, _pinyin);
                }
                if (string_pos(_pinyinQuery, _pinyin) > 0) array_push(_matches, _offer);
            }
        }
        _ui.rows = _matches;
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

function PointShop_ShopLayout() {
    var _width = display_get_gui_width(), _height = display_get_gui_height();
    var _ui = PointShop_ShopState(), _g = _ui.layout;
    if (is_struct(_g) && _g.width == _width && _g.height == _height) return _g;
    var _zoom = min(_width / 1140, _height / 630), _gridX = 154, _searchRight = 538;
    // Match the upper play area between the left item list, map and hotbar.
    _g = {width: _width, height: _height, cells: [], tabs: [],
        z: _zoom, x: _width * 0.5375 - 294 * _zoom, y: _height * 0.283 - 147 * _zoom, bounds: [0, 0, 588, 294],
        gridX: _gridX, gridY: 56, gridBottom: 240, cardW: 42, cardH: 42, gap: 4, columns: 9, visible: 36,
        search: [_gridX, 10, _searchRight - _gridX, 25], clearSearch: [_searchRight - 24, 10, 24, 25],
        close: [549, 10, 26, 25]};
    for (var _i = 0; _i < 6; _i++) array_push(_g.tabs, PointShop_BranchCard(_g, _i));
    // Derive the drawing rectangles from the same local bounds used for input.
    for (var _i = 0; _i < _g.visible; _i++) {
        var _card = PointShop_ShopCard(_g, _i), _x = _card[0], _y = _card[1];
        var _right = _x + _card[2], _bottom = _y + _card[3];
        var _x1 = _g.x + _x * _zoom, _y1 = _g.y + _y * _zoom;
        var _x2 = _g.x + _right * _zoom, _y2 = _g.y + _bottom * _zoom;
        array_push(_g.cells, {left: _x1, top: _y1, right: _x2, bottom: _y2,
            innerLeft: _x1 + _zoom, innerTop: _y1 + _zoom, innerRight: _x2 - _zoom, innerBottom: _y2 - _zoom,
            cx: _g.x + (_x + _card[2] * 0.5) * _zoom, cy: _g.y + (_y + _card[3] * 0.5) * _zoom});
    }
    _ui.layout = _g;
    return _g;
}

function PointShop_ShopHit(_x, _y, _r) {
    return _x >= _r[0] && _x < _r[0] + _r[2] && _y >= _r[1] && _y < _r[1] + _r[3];
}

function PointShop_ShopCard(_g, _index) {
    return [_g.gridX + (_index mod _g.columns) * (_g.cardW + _g.gap),
        _g.gridY + (_index div _g.columns) * (_g.cardH + _g.gap), _g.cardW, _g.cardH];
}

// Both hover and purchase use the same cell and the same half-open gap test.
function PointShop_CardAt(_g, _x, _y, _count) {
    if (_x < _g.gridX || _y < _g.gridY || _y >= _g.gridBottom) return -1;
    var _column = (_x - _g.gridX) div (_g.cardW + _g.gap);
    if (_column >= _g.columns) return -1;
    var _i = ((_y - _g.gridY) div (_g.cardH + _g.gap)) * _g.columns + _column;
    if (_i >= min(_g.visible, _count) || !PointShop_ShopHit(_x, _y, PointShop_ShopCard(_g, _i))) return -1;
    return _i;
}

function PointShop_BranchCard(_g, _index) {
    return [17, _g.gridY + _index * 31, 123, 28];
}

function PointShop_ShopItemName(_offer) {
    if (_offer.item == "PointShop@point_coin") return PointShop_Text("Point Coin", "积分币");
    var _id = variable_struct_get(_offer, "recipe");
    var _recipe = is_undefined(_id) ? undefined : PointShop_RecipeRow(_id);
    if (!is_undefined(_recipe)) {
        return variable_global_get("__DB_ITEM")[_recipe[2]][2] + PointShop_Text(" Blueprint", "蓝图");
    }
    var _item = variable_global_get("__DB_ITEM")[_offer.item];
    var _name = _item[2];
    if (string_pos("{$refMob}", _name) != 0) {
        var _ref = _item[variable_global_get("__STR_E_ITEM_DATA").ref_mob];
        var _mob = variable_global_get("__DB_MOB")[_ref];
        return string_replace_all(_name, "{$refMob}", _mob[variable_global_get("__STR_E_MOB_DATA").name]);
    }
    return _name;
}

function PointShop_ShopLabel(_pair) { return _pair[PointShop_Chinese() ? 1 : 0]; }

function PointShop_BuySelected(_ui) {
    if (array_length(_ui.rows) == 0) return;
    var _offer = PointShop_ShopQuote(_ui.rows[_ui.selected]);
    if (is_undefined(_offer.area)) { _ui.result = "unvisited"; return; }
    var _result = PointShop_Exchange(_offer.area, _offer.item, _offer.quantity, _offer.price, _offer.gate,
        variable_struct_get(_offer, "recipe"));
    _ui.result = _result.status;
}

function PointShop_HandleCards(_ui, _g, _x, _y, _left, _wheel) {
    var _n = array_length(_ui.rows);
    if (_n == 0) return;
    if (_x < _g.gridX || _x >= 575 || _y < _g.gridY || _y >= _g.gridBottom) return;
    var _last = max(0, ceil((_n - _g.visible) / _g.columns) * _g.columns);
    _ui.offset = clamp(_ui.offset + _wheel * _g.columns, 0, _last);
    if (!_left) return;
    var _i = PointShop_CardAt(_g, _x, _y, _n - _ui.offset);
    if (_i < 0) return;
    _ui.selected = _ui.offset + _i; _ui.result = "";
    PointShop_BuySelected(_ui);
}

function PointShop_SuppressPointer(_left, _right) {
    var _keys = [];
    if (_left) _keys = ["__K_USE_ITEM", "__K_USE_ITEM_PRESSED", "__K_USE_ITEM_RELEASED",
        "__K_MENU_LEFT_CLICK", "__K_MENU_LEFT_CLICK_PRESSED", "__K_MENU_LEFT_CLICK_RELEASED",
        "__K_INVENTORY_PICKUP_ITEM_PRESSED", "__K_INVENTORY_PICKUP_ITEM_RELEASED"];
    if (_right) _keys = array_concat(_keys, ["__K_USE_ITEM_ALT", "__K_USE_ITEM_ALT_PRESSED", "__K_USE_ITEM_ALT_RELEASED",
        "__K_MENU_RIGHT_CLICK", "__K_MENU_RIGHT_CLICK_PRESSED", "__K_MENU_RIGHT_CLICK_RELEASED", "__K_INVENTORY_DROP_ITEM_PRESSED"]);
    for (var _i = 0; _i < array_length(_keys); _i++) {
        if (variable_global_exists(_keys[_i])) variable_global_set(_keys[_i], false);
    }
}

function PointShop_NativeModal() {
    return MINIMAP.fullscreen || instance_exists(objGUIMenuController) || instance_exists(objGUICodexController)
        || instance_exists(objGUICraftingController) || instance_exists(objGUIShopController);
}

function PointShop_RouteShopPointer(_ui, _inside, _left, _leftActive, _right, _rightActive, _wheel) {
    // Ownership follows the press, not hover. A release outside the window must
    // not drop an inventory item, and a drag started outside remains native.
    _ui.ownsLeft = _leftActive && (_left ? _inside : _ui.ownsLeft);
    _ui.ownsRight = _rightActive && (_right ? _inside : _ui.ownsRight);
    if (_ui.ownsLeft || _ui.ownsRight) PointShop_SuppressPointer(_ui.ownsLeft, _ui.ownsRight);
    if (_inside && _wheel != 0) PointShop_BlockHotbarScroll();
}

function PointShop_BlockHotbarScroll() {
    // The input controller has already read the wheel. The native player
    // consumes these two cached slot-change actions, not the shop's wheel delta.
    variable_global_set("__K_SELECT_ITEM_LEFT_PRESSED", false);
    variable_global_set("__K_SELECT_ITEM_RIGHT_PRESSED", false);
}

OnModLoad(function() {
    ini_open("point_shop.ini");
    var _x = ini_read_real("BalanceHUD", "X", -1), _y = ini_read_real("BalanceHUD", "Y", -1);
    ini_close();
    variable_global_set("__PointShopUi", {open: false, closing: false, ownsLeft: false, ownsRight: false,
        selected: 0, offset: 0, rows: [], result: "", layout: undefined,
        world: "", branchKey: "", branch: 0, branches: [], menuOffset: 0,
        panel: false, panelBranches: [], panelOffset: 0, pendingBranch: undefined,
        panelLayout: undefined, panelMetrics: undefined,
        panelX: _x, panelY: _y, panelDrag: undefined, panelAccount: undefined, panelIsland: undefined, panelLocale: -1,
        inventoryOpen: method(undefined, asset_get_index("container_get_open")),
        showInventory: method(undefined, asset_get_index("container_open")),
        closeInventory: method(undefined, asset_get_index("container_close_all")),
        pickedItem: method(undefined, asset_get_index("container_get_global_picked_item")),
        blueprintBadge: method(undefined, asset_get_index("draw_sprite_ext_blueprint")),
        shopFrame: asset_get_index("sprGUI9SliceShop"),
        query: "", editor: noone, searchRelease: false, searchLocale: -1, pinyinNames: {},
        font: undefined, fontName: "", locale: -1, fontLabels: {},
        measure: method(undefined, asset_get_index("scribble")),
        textScale: method(undefined, asset_get_index("draw_get_text_scale"))});
});

OnModUpdate(function() {
    var _ui = PointShop_ShopState(), _p = MY_PLAYER, _s = variable_global_get("__PointShopCoins");
    if (!instance_exists(_p) || _p.isDead || !MINIMAP.initialized || _s.online() || _p.netRegion != WORLD.currentRegion) {
        PointShop_EndShopSearch(_ui);
        _ui.open = false; _ui.closing = false; _ui.panel = false; _ui.pendingBranch = undefined; _ui.panelDrag = undefined;
        _ui.ownsLeft = false; _ui.ownsRight = false;
        return;
    }
    var _pressed = mouse_check_button_pressed(mb_left), _right = mouse_check_button_pressed(mb_right);
    var _rightDown = mouse_check_button(mb_right), _rightReleased = mouse_check_button_released(mb_right);
    var _leftActive = _pressed || mouse_check_button(mb_left) || mouse_check_button_released(mb_left);
    var _rightActive = _right || _rightDown || _rightReleased;
    if (!_ui.open) { PointShop_StepInventory(_ui, _pressed, _leftActive, _right, _rightDown, _rightReleased); return; }
    var _g = PointShop_ShopLayout();
    var _x = (device_mouse_x_to_gui(0) - _g.x) / _g.z, _y = (device_mouse_y_to_gui(0) - _g.y) / _g.z;
    PointShop_StepOpenShop(_ui, _g, _x, _y, _pressed, _leftActive, _right, _rightActive, mouse_wheel_down() - mouse_wheel_up());
});

function PointShop_StepOpenShop(_ui, _g, _x, _y, _left, _leftActive, _right, _rightActive, _wheel) {
    var _suspended = PointShop_NativeModal();
    var _inside = !_suspended && PointShop_ShopHit(_x, _y, _g.bounds);
    PointShop_RouteShopPointer(_ui, _inside, _left, _leftActive, _right, _rightActive, _wheel);
    var _editing = instance_exists(_ui.editor), _keysHere = _inside && !instance_exists(objGUITextInput);
    if (_suspended) {
        if (_editing) PointShop_EndShopSearch(_ui);
        return;
    }
    PointShop_RaiseShopLayer();
    var _escape = keyboard_check_pressed(vk_escape);
    var _returning = keyboard_check(vk_escape) || keyboard_check_released(vk_escape) || _escape;
    if (_returning && (_keysHere || _editing || _ui.closing || _ui.searchRelease))
        variable_global_set("__K_PAUSE_PRESSED", false);
    if (_ui.searchRelease) {
        if (!_ui.ownsLeft && !_ui.ownsRight && !_returning && !keyboard_check(vk_enter)
            && !keyboard_check_released(vk_enter)) _ui.searchRelease = false;
        return;
    }
    if (_escape && _keysHere) _ui.closing = true;
    if (_ui.closing) {
        PointShop_EndShopSearch(_ui);
        if (!_ui.ownsLeft && !_ui.ownsRight && !_returning) {
            _ui.open = false; _ui.closing = false;
        }
        return;
    }
    var _pressed = _inside && _left;
    var _locale = variable_global_get("__LANG_ENUM");
    if (_ui.searchLocale != _locale) {
        _ui.searchLocale = _locale;
        if (_ui.query != "" && array_length(_ui.branches) > 0) PointShop_FilterShop(_ui);
    }
    if (_pressed && PointShop_ShopHit(_x, _y, _g.close)) { _ui.closing = true; return; }
    if (_pressed && _ui.query != "" && PointShop_ShopHit(_x, _y, _g.clearSearch)) {
        PointShop_EndShopSearch(_ui);
        PointShop_SetShopQuery(_ui, "");
        return;
    }
    if (_editing) {
        PointShop_SetShopQuery(_ui, _ui.editor.text);
        // Native Enter confirms the editor or an IME candidate, never a purchase.
        var _composing = variable_global_exists("__IME_TYPING") && variable_global_get("__IME_TYPING");
        if ((!_composing && _escape) || (_left && !PointShop_ShopHit(_x, _y, _g.search))
            || (_right && !_inside)) PointShop_EndShopSearch(_ui);
        return;
    }
    if (!_inside) return;
    if (_pressed && PointShop_ShopHit(_x, _y, _g.search)) { PointShop_StartShopSearch(_ui); return; }
    var _branches = array_length(_ui.branches);
    if (_branches == 0) return;
    if (_x >= 17 && _x < 147 && _y >= _g.gridY && _y < _g.gridBottom) {
        _ui.menuOffset = clamp(_ui.menuOffset + _wheel, 0, max(0, _branches - 6));
        if (_pressed) for (var _i = 0; _i < min(6, _branches - _ui.menuOffset); _i++) {
            if (!PointShop_ShopHit(_x, _y, _g.tabs[_i])) continue;
            var _index = _ui.menuOffset + _i;
            if (_ui.branch != _index) PointShop_SelectBranch(_ui, _index);
            return;
        }
    }
    var _moveBranch = _keysHere ? keyboard_check_pressed(vk_pagedown) - keyboard_check_pressed(vk_pageup) : 0;
    if (_moveBranch != 0) {
        var _index = clamp(_ui.branch + _moveBranch, 0, _branches - 1);
        if (_ui.branch != _index) PointShop_SelectBranch(_ui, _index);
        return;
    }
    PointShop_HandleCards(_ui, _g, _x, _y, _pressed, _wheel);
}

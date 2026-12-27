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
    var _world = PointShop_WorldToken(false);
    var _previous = _ui.world == _world ? _ui.branchKey : "";
    var _keep = -1, _here = PointShop_AreaKey();
    _ui.world = _world;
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
        _ui.otherShops = undefined;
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

function PointShop_ShopLayout() {
    var _width = display_get_gui_width(), _height = display_get_gui_height();
    var _ui = PointShop_ShopState(), _g = _ui.layout;
    var _wx = window_get_width(), _wy = window_get_height();
    if (is_struct(_g) && _g.width == _width && _g.height == _height && _g.wx == _wx && _g.wy == _wy) return _g;
    var _px = _wx/_width, _py = _wy/_height;
    var _zoom = min(_width / 1140, _height / 630), _gridX = 154, _searchRight = 538;
    // Match the upper play area between the left item list, map and hotbar.
    _g = {width: _width, height: _height, wx: _wx, wy: _wy, px: _px, py: _py, cells: [], tabs: [],
        z: _zoom, x: _width * 0.5375 - 294 * _zoom, y: _height * 0.283 - 147 * _zoom, bounds: [0, 0, 588, 294],
        gridX: _gridX, gridY: 56, gridBottom: 240, cardW: 42, cardH: 42, gap: 4, columns: 9, visible: 36,
        findShops: [278, 149, 174, 29],
        search: [_gridX, 15, _searchRight - _gridX, 24], clearSearch: [_searchRight - 24, 15, 24, 24],
        close: [547, 14, 24, 26], prepared: false};
    _g.scale = _zoom * min(_px, _py);
    _g.pen = max(1, round(_g.scale));
    _g.side = 2 * floor(_g.cardW * _g.scale / 2) + 1;
    _g.framePixels = PointShop_PixelRect(_g, 0, 0, _g.bounds[2], _g.bounds[3]);
    var _button = _g.close;
    _g.buttonPixels = PointShop_PixelRect(_g, _button[0], _button[1], _button[2], _button[3]);
    for (var _i = 0; _i < 6; _i++) array_push(_g.tabs, PointShop_BranchCard(_g, _i));
    // Derive the drawing rectangles from the same local bounds used for input.
    for (var _i = 0; _i < _g.visible; _i++) {
        var _card = PointShop_ShopCard(_g, _i), _x = _card[0], _y = _card[1];
        var _cx = _g.x + (_x + _card[2]*0.5) * _zoom, _cy = _g.y + (_y + _card[3]*0.5) * _zoom;
        var _left = round(_cx*_px - _g.side/2), _top = round(_cy*_py - _g.side/2);
        array_push(_g.cells, {cx:_cx, cy:_cy, left:_left, top:_top, x0:_left/_px, y0:_top/_py});
    }
    _ui.layout = _g;
    return _g;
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
    PointShop_ClearActions(_keys);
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
        panel: false, panelBranch: undefined, pendingBranch: undefined,
        panelLayout: undefined, panelMetrics: undefined,
        panelX: _x, panelY: _y, panelDrag: undefined, panelAccount: undefined, panelIsland: undefined, panelLocale: -1,
        inventoryOpen: method(undefined, asset_get_index("container_get_open")),
        showInventory: method(undefined, asset_get_index("container_open")),
        pickedItem: method(undefined, asset_get_index("container_get_global_picked_item")),
        blueprintBadge: method(undefined, asset_get_index("draw_sprite_ext_blueprint")),
        skin: undefined,
        query: "", otherShops: undefined, editor: noone, searchRelease: false, searchLocale: -1, pinyinNames: {},
        font: undefined, fontName: "", locale: -1, fontLabels: {},
        measure: method(undefined, asset_get_index("scribble")),
        textScale: method(undefined, asset_get_index("draw_get_text_scale"))});
});

OnModUpdate(function() {
    var _ui = PointShop_ShopState(), _s = variable_global_get("__PointShopCoins");
    if (is_undefined(_s.activeAccount)) {
        PointShop_EndShopSearch(_ui);
        _ui.open = false; _ui.closing = false; _ui.panel = false; _ui.pendingBranch = undefined; _ui.panelDrag = undefined;
        _ui.ownsLeft = false; _ui.ownsRight = false; _ui.otherShops = undefined;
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
    var _locale = variable_global_get("__LANG_ENUM");
    var _looking = !is_undefined(_ui.otherShops);
    if (_ui.searchLocale != _locale) {
        _ui.searchLocale = _locale;
        if (_ui.query != "" && array_length(_ui.branches) > 0) PointShop_FilterShop(_ui);
        if (_looking) return;
    }
    var _scanning = _looking && _ui.otherShops.branch < array_length(_ui.branches);
    if (_scanning) PointShop_ScanShops(_ui, _ui.otherShops);
    if (_ui.searchRelease) {
        if (!_ui.ownsLeft && !_ui.ownsRight && !_returning && !keyboard_check(vk_enter)
            && !keyboard_check_released(vk_enter)) _ui.searchRelease = false;
        return;
    }
    if (_escape && _keysHere) _ui.closing = true;
    if (_ui.closing) {
        PointShop_EndShopSearch(_ui);
        if (!_ui.ownsLeft && !_ui.ownsRight && !_returning) {
            _ui.open = false; _ui.closing = false; _ui.otherShops = undefined;
        }
        return;
    }
    var _pressed = _inside && _left;
    if (_pressed && PointShop_ShopHit(_x, _y, _g.close)) { _ui.closing = true; return; }
    if (_pressed && _ui.query != "" && PointShop_ShopHit(_x, _y, _g.clearSearch)) {
        PointShop_EndShopSearch(_ui);
        PointShop_SetShopQuery(_ui, "");
        return;
    }
    if (_pressed && array_length(_ui.rows) == 0 && PointShop_FindShops(_ui, _g, _x, _y)) return;
    if (_editing) {
        PointShop_SetShopQuery(_ui, _ui.editor.text);
        // Native Enter confirms the editor or an IME candidate, never a purchase.
        var _composing = variable_global_exists("__IME_TYPING") && variable_global_get("__IME_TYPING");
        if ((!_composing && _escape) || (_left && !PointShop_ShopHit(_x, _y, _g.search))
            || (_right && !_inside)) PointShop_EndShopSearch(_ui);
        return;
    }
    if (!_inside) return;
    if (_pressed && PointShop_ShopHit(_x, _y, _g.search)) {
        _ui.otherShops = undefined;
        PointShop_StartShopSearch(_ui);
        return;
    }
    var _branches = array_length(_ui.branches);
    if (_branches == 0) return;
    if (_x >= 17 && _x < 147 && _y >= _g.gridY && _y < _g.gridBottom) {
        _ui.menuOffset = clamp(_ui.menuOffset + _wheel, 0, max(0, _branches - 6));
        if (_pressed) for (var _i = 0; _i < min(6, _branches - _ui.menuOffset); _i++) {
            if (!PointShop_ShopHit(_x, _y, _g.tabs[_i])) continue;
            var _index = _ui.menuOffset + _i;
            if (_ui.branch != _index || _looking) PointShop_SelectBranch(_ui, _index);
            return;
        }
    }
    var _moveBranch = _keysHere ? keyboard_check_pressed(vk_pagedown) - keyboard_check_pressed(vk_pageup) : 0;
    if (_moveBranch != 0) {
        var _index = clamp(_ui.branch + _moveBranch, 0, _branches - 1);
        if (_ui.branch != _index) PointShop_SelectBranch(_ui, _index);
        return;
    }
    if (_scanning) return;
    if (_looking) PointShop_HandleResults(_ui, _g, _x, _y, _pressed, _wheel);
    else PointShop_HandleCards(_ui, _g, _x, _y, _pressed, _wheel);
}

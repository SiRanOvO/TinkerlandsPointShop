function PointShop_PanelLayout() {
    var _ui = PointShop_ShopState(), _w = display_get_gui_width(), _h = display_get_gui_height();
    var _z = min(_w / 850, _h / 475);
    var _g = {x: 0, y: 0, z: _z, width: 58, visible: 3};
    var _height = PointShop_PanelHeight(_g, array_length(_ui.panelBranches)) * _z;
    _g.maxX = max(0, _w - _g.width * _z);
    _g.maxY = max(0, _h - _height);
    _g.x = _ui.panelX < 0 ? _g.maxX * 0.5 : clamp(_ui.panelX * _w, 0, _g.maxX);
    _g.y = _ui.panelY < 0 ? 26 * _z : clamp(_ui.panelY * _h, 0, _g.maxY);
    return _g;
}

function PointShop_PanelRow(_g, _index) { return [2, 2 + _index * 14, _g.width - 4, 13]; }

function PointShop_PanelHeight(_g, _entries) { return 4 + min(_g.visible, _entries) * 14; }

function PointShop_BackpackOpen(_ui) {
    var _isOpen = _ui.inventoryOpen, _bag = variable_global_get("__INVENTORY");
    return _isOpen(_bag);
}

function PointShop_ShowBackpack(_ui) {
    var _open = _ui.showInventory, _bag = variable_global_get("__INVENTORY");
    _open(_bag);
}

function PointShop_RefreshInventoryPanel(_ui) {
    _ui.query = ""; _ui.searchRelease = false;
    PointShop_RegisterCatalogIsland();
    PointShop_SetOffers(PointShop_CatalogRows());
    var _here = PointShop_AreaKey();
    _ui.panelBranches = [];
    for (var _i = 0; _i < array_length(_ui.branches); _i++) {
        var _branch = _ui.branches[_i];
        if (_branch.wallet == _here) array_insert(_ui.panelBranches, 0, _i);
        else if (!is_undefined(_branch.area) || PointShop_Balance(_branch.wallet) > 0) array_push(_ui.panelBranches, _i);
    }
    if (array_length(_ui.panelBranches) == 0 && array_length(_ui.branches) > 0)
        array_push(_ui.panelBranches, _ui.branch);
    _ui.panelOffset = 0;
}

function PointShop_StepInventory(_ui, _pressed, _leftActive, _rightPressed, _rightDown, _rightReleased) {
    var _suspended = PointShop_NativeModal();
    if (!is_undefined(_ui.pendingBranch)) {
        if (_leftActive) PointShop_SuppressPointer(true, false);
        else {
            if (!_suspended) {
                PointShop_SelectBranch(_ui, _ui.pendingBranch);
                _ui.open = true; _ui.panel = false;
            }
            _ui.pendingBranch = undefined;
        }
        return;
    }
    if (_suspended) {
        if (!is_undefined(_ui.panelDrag) && (_rightPressed || _rightDown || _rightReleased))
            PointShop_SuppressPointer(false, true);
        else _ui.panelDrag = undefined;
        _ui.panel = false;
        return;
    }
    var _account = PointShop_Account(true);
    if (!_ui.panel || _ui.panelAccount != _account || _ui.panelIsland != WORLD.name) {
        PointShop_RefreshInventoryPanel(_ui);
        _ui.panelAccount = _account; _ui.panelIsland = WORLD.name;
        _ui.panel = true;
    }
    PointShop_RaiseShopLayer();
    var _getPicked = _ui.pickedItem, _picked = _getPicked();
    if (!window_has_focus() || instance_exists(objGUITextInput) || !is_undefined(_picked)) {
        _ui.panelDrag = undefined;
        return;
    }
    var _g = PointShop_PanelLayout();
    var _mouseX = device_mouse_x_to_gui(0), _mouseY = device_mouse_y_to_gui(0);
    if (PointShop_HandlePanelDrag(_ui, _g, _mouseX, _mouseY, _rightPressed, _rightDown, _rightReleased)) return;
    var _x = (_mouseX - _g.x) / _g.z, _y = (_mouseY - _g.y) / _g.z;
    PointShop_HandleInventoryPanel(_ui, _g, _x, _y, _pressed, mouse_wheel_down() - mouse_wheel_up());
}

function PointShop_HandlePanelDrag(_ui, _g, _mouseX, _mouseY, _pressed, _down, _released) {
    var _drag = _ui.panelDrag;
    if (is_undefined(_drag)) {
        var _count = array_length(_ui.panelBranches);
        if (!_pressed || _count == 0 || !PointShop_ShopHit(_mouseX, _mouseY,
            [_g.x, _g.y, _g.width * _g.z, PointShop_PanelHeight(_g, _count) * _g.z])) return false;
        _ui.panelDrag = {dx: _mouseX - _g.x, dy: _mouseY - _g.y, moved: false};
        PointShop_SuppressPointer(false, true);
        return true;
    }
    PointShop_SuppressPointer(false, true);
    if (_down || _released) {
        var _x = clamp(_mouseX - _drag.dx, 0, _g.maxX), _y = clamp(_mouseY - _drag.dy, 0, _g.maxY);
        if (abs(_x - _g.x) > 0.001 || abs(_y - _g.y) > 0.001) {
            _ui.panelX = _x / display_get_gui_width();
            _ui.panelY = _y / display_get_gui_height();
            _drag.moved = true;
        }
    }
    if (!_down) {
        if (_drag.moved) {
            ini_open("point_shop.ini");
            ini_write_real("BalanceHUD", "X", _ui.panelX);
            ini_write_real("BalanceHUD", "Y", _ui.panelY);
            ini_close();
        }
        _ui.panelDrag = undefined;
    }
    return true;
}

function PointShop_HandleInventoryPanel(_ui, _g, _x, _y, _pressed, _wheel) {
    var _entries = array_length(_ui.panelBranches);
    if (_wheel != 0 && PointShop_ShopHit(_x, _y, [0, 0, _g.width, PointShop_PanelHeight(_g, _entries)])) {
        _ui.panelOffset = clamp(_ui.panelOffset + _wheel, 0, max(0, _entries - _g.visible));
        PointShop_BlockHotbarScroll();
    }
    if (!_pressed) return;
    for (var _i = 0; _i < min(_g.visible, _entries - _ui.panelOffset); _i++) {
        if (!PointShop_ShopHit(_x, _y, PointShop_PanelRow(_g, _i))) continue;
        _ui.pendingBranch = _ui.panelBranches[_ui.panelOffset + _i];
        PointShop_SuppressPointer(true, false);
        return;
    }
}

function PointShop_DrawInventoryPanel(_ui, _guiX, _guiY) {
    if (!_ui.panel) return;
    var _count = array_length(_ui.panelBranches);
    if (_count == 0) return;
    var _g = PointShop_PanelLayout(), _visible = min(_g.visible, _count), _h = PointShop_PanelHeight(_g, _count);
    var _old = draw_get_color(), _alpha = draw_get_alpha();
    var _price = make_color_rgb(249, 213, 140), _hoverPrice = make_color_rgb(255, 235, 193);
    var _scrollbar = make_color_rgb(123, 210, 192);
    var _x = (_guiX - _g.x) / _g.z, _y = (_guiY - _g.y) / _g.z;
    draw_set_alpha(0.92);
    PointShop_Box(_g, 0, 0, _g.width, _h, make_color_rgb(22, 32, 52));
    draw_set_alpha(1);
    if (_count > _g.visible) {
        var _track = _h - 6, _thumb = max(6, _track * _visible / _count);
        PointShop_Box(_g, _g.width - 3, 3 + (_track - _thumb) * _ui.panelOffset / (_count - _visible), 1, _thumb, _scrollbar);
    }
    for (var _i = 0; _i < _visible; _i++) {
        var _row = PointShop_PanelRow(_g, _i), _mid = _row[1] + 6.5;
        var _branch = _ui.branches[_ui.panelBranches[_ui.panelOffset + _i]];
        var _hover = PointShop_ShopHit(_x, _y, _row);
        PointShop_ShopSprite(_g, _branch.icon, 10, _mid, 11, _hover ? 1 : 0.84);
        var _number = string(PointShop_Balance(_branch.wallet));
        var _textSize = PointShop_FitTextScale(_ui, _number, 32, 1.04);
        PointShop_Line(_g, _g.width - 6, _mid, _number, _hover ? _hoverPrice : _price, _textSize, 6);
    }
    draw_set_color(_old);
    draw_set_alpha(_alpha);
}

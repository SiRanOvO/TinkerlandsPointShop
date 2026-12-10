OnModLoad(function() {
    ini_open("point_shop.ini");
    var _normal = clamp(floor(ini_read_real("Rewards", "Normal", 1)), 1, 999);
    var _elite = clamp(floor(ini_read_real("Rewards", "Elite", 3)), 1, 999);
    var _boss = clamp(floor(ini_read_real("Rewards", "Boss", 5)), 1, 999);
    var _transferQuantity = 10;
    var _transferCost = max(_transferQuantity + 1, floor(ini_read_real("Transfer", "Price", 50)));
    var _priceScale = clamp(floor(ini_read_real("Prices", "Multiplier", @DEFAULT_PRICE_SCALE@)), 1, 100);
    ini_close();
    variable_global_set("__PointShopCoins", {online: method(undefined, asset_get_index("net_is_connected")),
        normal: _normal, elite: _elite, boss: _boss, transferLot: [_transferQuantity, _transferCost],
        priceScale: _priceScale, settingsAttempted: false,
        pickupText: method(undefined, asset_get_index("fx_item_get")),
        pickupObject: asset_get_index("objFXItemNotification"), notice: noone, noticeArea: "",
        coinNameLocale: undefined, islandLabels: PointShop_CatalogIslandLabels(),
        walletRoutes: PointShop_WalletRoutes(), routedAccount: undefined,
        catalogWorld: undefined, catalogIsland: ""});
});

function PointShop_ShowIslandPickup(_s, _player, _area, _amount) {
    var _noticeRow = ds_map_find_value(variable_global_get("__DICTIONARY_DB_ITEM__"), "PointShop@island_notice_placeholder");
    if (is_undefined(_noticeRow)) {
        _s.pickupText(_player.x, _player.y, "PointShop@point_coin", _amount);
        return;
    }
    _s.noticeArea = _area;
    var _island = PointShop_WalletIsland(WORLD.islandID), _labels = _s.islandLabels;
    var _label = _island >= 0 && _island < array_length(_labels) ? _labels[_island] : undefined;
    var _name = is_undefined(_label) ? PointShop_Text("Points", "积分") : PointShop_Text(_label[0], _label[1]);
    var _rows = variable_global_get("__DB_ITEM"), _field = variable_global_get("__STR_E_ITEM_DATA").name;
    var _row = _rows[_noticeRow];
    _row[_field] = _name;
    _rows[_noticeRow] = _row;
    variable_global_set("__DB_ITEM", _rows);
    _s.pickupText(_player.x, _player.y, "PointShop@island_notice_placeholder", _amount);
    for (var _i = 0; _i < instance_number(_s.pickupObject); _i++) {
        var _fx = instance_find(_s.pickupObject, _i);
        if (_fx.itemID != "PointShop@island_notice_placeholder") continue;
        _s.notice = _fx;
        break;
    }
}

OnMobSpawn(function(_mob) {
    var _s = variable_global_get("__PointShopCoins");
    if (_s.online() || _mob.isCritter) return;
    var _row = variable_global_get("__DB_MOB")[_mob.mobID], _fields = variable_global_get("__STR_E_MOB_DATA");
    var _nativeLoot = _mob.loot;
    if (!is_array(_nativeLoot)) {
        // Some real enemies have no normal-loot table (e.g. ghoul). A missing
        // table alone must not deny coins. Exclude mock/dev entities and traps.
        if (!_row[72] || _row[5] <= 0 || _row[1] == "dev_mob") return;
        _nativeLoot = [];
    }
    // Put the currency in the instance's native normal-loot pool. Native death still decides eligibility.
    var _value = _mob.isBoss && string_pos("minion_", _row[1]) != 1 ? _s.boss
        : _row[_fields.miniboss] ? _s.elite : _s.normal;
    var _loot = [];
    array_copy(_loot, 0, _nativeLoot, 0, array_length(_nativeLoot));
    var _dbItem = asset_get_index("db_item");
    array_push(_loot, ["PointShop@point_coin", 1, _value, _value, _dbItem]);
    _mob.loot = _loot;
});

OnModUpdate(function() {
    var _s = variable_global_get("__PointShopCoins"), _player = MY_PLAYER;
    if (!instance_exists(_player) || _player.isDead || !MINIMAP.initialized || _s.online()
        || WORLD.currentRegion != _player.netRegion || variable_global_get("__PAUSE_ENTITIES")) return;
    var _area = PointShop_AreaKey();
    if (instance_exists(_s.notice) && _s.noticeArea != _area) instance_destroy(_s.notice);
    var _gained = 0;
    for (var _i = instance_number(objItem) - 1; _i >= 0; _i--) {
        var _drop = instance_find(objItem, _i);
        if (_drop.itemID != "PointShop@point_coin" || _drop.netRegion != _player.netRegion) continue;
        // Point coins do not occupy bag slots when picked up. Disable the native bag transfer for them only.
        _drop.canBePicked = false;
        if (_drop.pickupDelay > 0 || point_distance(_drop.x, _drop.y, _player.x, _player.y) > 24) continue;
        _gained += _drop.quantity;
        instance_destroy(_drop);
    }
    if (_gained > 0) {
        PointShop_Credit(_area, _gained);
        // The native item pickup notification handles its own merge, positioning
        // and expiration; it does not put the displayed item into the bag.
        PointShop_ShowIslandPickup(_s, _player, _area, _gained);
    }
});

OnModLoad(function() {
    ini_open("point_shop.ini");
    var _normal = clamp(floor(ini_read_real("Rewards", "Normal", 1)), 1, 999);
    var _elite = clamp(floor(ini_read_real("Rewards", "Elite", 3)), 1, 999);
    var _boss = clamp(floor(ini_read_real("Rewards", "Boss", 5)), 1, 999);
    var _transferQuantity = 10;
    var _transferCost = max(_transferQuantity + 1, floor(ini_read_real("Transfer", "Price", 50)));
    var _priceScale = clamp(floor(ini_read_real("Prices", "Multiplier", @DEFAULT_PRICE_SCALE@)), 1, 100);
    ini_close();
    global.PointShopDrops = [];
    variable_global_set("__PointShopCoins", {online: method(undefined, asset_get_index("net_is_connected")),
        hasBuff: method(undefined, asset_get_index("entity_buff_ongoing")),
        normal: _normal, elite: _elite, boss: _boss, transferLot: [_transferQuantity, _transferCost],
        priceScale: _priceScale, settingsAttempted: false,
        pickupText: method(undefined, asset_get_index("fx_item_get")),
        pickupObject: asset_get_index("objFXItemNotification"), notice: noone, noticeArea: "",
        dropRegion: undefined, dropIsland: "", dropPlayer: noone,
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
    // The label normally stays the same through a whole farming session.
    // Leave the shared native item database alone unless the display name changed.
    if (_row[_field] != _name) {
        _row[_field] = _name;
        _rows[_noticeRow] = _row;
        variable_global_set("__DB_ITEM", _rows);
    }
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
        if (!_row[_fields.can_be_damaged] || _row[_fields.body_damage] <= 0 || _row[1] == "dev_mob") return;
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

OnItemCreate(function(_drop) {
    // Native creation can fire before itemID is assigned. Classify on the next update.
    array_push(global.PointShopDrops, _drop);
});

OnModUpdate(function() {
    var _s = variable_global_get("__PointShopCoins"), _player = MY_PLAYER;
    if (!instance_exists(_player) || _player.isDead || !MINIMAP.initialized || _s.online()
        || WORLD.currentRegion != _player.netRegion) {
        _s.dropPlayer = noone;
        if (array_length(global.PointShopDrops)) global.PointShopDrops = [];
        return;
    }
    if (variable_global_get("__PAUSE_ENTITIES")) return;
    var _area = undefined;
    if (instance_exists(_s.notice)) {
        _area = PointShop_AreaKey();
        if (_s.noticeArea != _area) instance_destroy(_s.notice);
    }
    var _gained = 0, _region = _player.netRegion, _px = _player.x, _py = _player.y;
    var _drops = global.PointShopDrops, _count = array_length(_drops), _keep = 0;
    // Revisit existing drops on arrival. Native traversal also wins for dense piles and large bursts.
    if (_s.dropRegion != _region || _s.dropIsland != WORLD.name || _s.dropPlayer != _player
        || (_count > 1 && _count * 3 >= instance_number(objItem))) {
        _s.dropRegion = _region;
        _s.dropIsland = WORLD.name;
        _s.dropPlayer = _player;
        with (objItem) {
            if (itemID != "PointShop@point_coin" || netRegion != _region) continue;
            canBePicked = false;
            if (pickupDelay > 0 || point_distance(x, y, _px, _py) > 24) {
                _drops[_keep++] = id;
                continue;
            }
            _gained += quantity;
            instance_destroy(id);
        }
    } else {
        for (var _i = 0; _i < _count; _i++) {
            var _drop = _drops[_i];
            if (!instance_exists(_drop) || _drop.itemID != "PointShop@point_coin" || _drop.netRegion != _region) continue;
            _drop.canBePicked = false;
            if (_drop.pickupDelay > 0 || point_distance(_drop.x, _drop.y, _px, _py) > 24) {
                if (_keep != _i) _drops[_keep] = _drop;
                _keep++;
                continue;
            }
            _gained += _drop.quantity;
            instance_destroy(_drop);
        }
    }
    if (_keep < _count) array_delete(_drops, _keep, _count - _keep);
    if (_gained > 0) {
        _area = _area ?? PointShop_AreaKey();
        PointShop_Credit(_area, _gained);
        // The native item pickup notification handles its own merge, positioning
        // and expiration; it does not put the displayed item into the bag.
        PointShop_ShowIslandPickup(_s, _player, _area, _gained);
    }
});

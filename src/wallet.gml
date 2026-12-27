// The native world header persists __WORLD_FLAGS. Each character separately
// persists __PLAYER_INFO, so no sidecar named only after a reusable save slot.
function PointShop_WorldToken(_create) {
    var _flags = variable_global_get("__WORLD_FLAGS");
    var _field = "PointShop@world_id";
    var _token = variable_struct_get(_flags, _field);
    if (is_undefined(_token) && _create) {
        _token = sha1_string_utf8(string(date_current_datetime()) + ":" + string(get_timer()) + ":"
            + string(irandom(2147483647)) + ":" + string(irandom(2147483647)));
        variable_struct_set(_flags, _field, _token);
    }
    return _token;
}

function PointShop_Account(_create) {
    var _world = PointShop_WorldToken(_create);
    var _info = variable_global_get("__PLAYER_INFO");
    var _field = "PointShop@accounts_v1";
    var _accounts = variable_struct_get(_info, _field);
    if (is_undefined(_accounts)) {
        if (!_create) return undefined;
        _accounts = {};
        variable_struct_set(_info, _field, _accounts);
    }
    if (is_undefined(_world)) return undefined;
    var _account = variable_struct_get(_accounts, _world);
    if (is_undefined(_account)) {
        if (!_create) return undefined;
        _account = {balances: {}, islandWallet: true, catalogTypes: {}};
        variable_struct_set(_accounts, _world, _account);
    }
    var _s = variable_global_get("__PointShopCoins");
    if (!variable_struct_exists(_account, "islandWallet") || !variable_struct_exists(_account, "catalogTypes"))
        PointShop_MigrateWallet(_account);
    if (_s.routedAccount != _account) {
        var _routes = _s.walletRoutes;
        for (var _island = 0; _island < array_length(_routes); _island++) {
            var _target = _routes[_island];
            if (!is_undefined(_target)) PointShop_MergeIslandBalance(_account,
                PointShop_IslandTypeKey(_island), PointShop_IslandTypeKey(_target));
        }
        _s.routedAccount = _account;
    }
    return _account;
}

function PointShop_MigrateWallet(_account) {
    if (!variable_struct_exists(_account, "islandWallet")) {
        // The internal v1 prototype stored each native island under island#region.
        // Migrate this character/world only; leave its clears and visits in place.
        var _old = _account.balances, _merged = {}, _keys = variable_struct_get_names(_old);
        for (var _i = 0; _i < array_length(_keys); _i++) {
            var _key = _keys[_i], _separator = string_last_pos("#", _key);
            var _island = _separator > 0 ? string_copy(_key, 1, _separator - 1) : _key;
            var _balance = variable_struct_get(_merged, _island) ?? 0;
            variable_struct_set(_merged, _island, _balance + variable_struct_get(_old, _key));
        }
        _account.balances = _merged;
        _account.islandWallet = true;
    }
    if (!variable_struct_exists(_account, "catalogTypes")) {
        _account.catalogTypes = {};
        var _oldIslands = variable_struct_get(_account, "catalogIslands") ?? {};
        var _keys = variable_struct_get_names(_oldIslands);
        for (var _i = 0; _i < array_length(_keys); _i++) {
            var _key = _keys[_i], _old = variable_struct_get(_oldIslands, _key);
            var _type = PointShop_IslandTypeKey(_old.typeID);
            var _record = PointShop_IslandTypeRecord(_account, _type, _old.typeID);
            var _regions = variable_struct_get_names(_old.regions);
            for (var _j = 0; _j < array_length(_regions); _j++)
                variable_struct_set(_record.regions, _regions[_j], true);
            if (variable_struct_get(_old, "coralUnderwater") == true) _record.coralUnderwater = true;
            if (variable_struct_get(_old, "dayNightDungeon") == true) _record.dayNightDungeon = true;
            PointShop_MergeIslandBalance(_account, _key, _type);
        }
    }
}

function PointShop_IslandTypeKey(_type) {
    var _keys = variable_global_get("__PointShopCoins").typeKeys;
    if (_type >= 0 && _type < array_length(_keys) && !is_undefined(_keys[_type])) return _keys[_type];
    return "type:" + string(_type);
}

function PointShop_WalletIsland(_island) {
    var _routes = variable_global_get("__PointShopCoins").walletRoutes;
    return _island >= 0 && _island < array_length(_routes) ? (_routes[_island] ?? _island) : _island;
}

function PointShop_AreaKey() {
    return PointShop_IslandTypeKey(PointShop_WalletIsland(WORLD.islandID));
}

function PointShop_IslandTypeRecord(_account, _key, _type) {
    var _record = variable_struct_get(_account.catalogTypes, _key);
    if (is_undefined(_record)) {
        _record = {typeID: _type, regions: {}};
        variable_struct_set(_account.catalogTypes, _key, _record);
    }
    return _record;
}

function PointShop_MergeIslandBalance(_account, _island, _type) {
    var _old = variable_struct_get(_account.balances, _island);
    if (is_undefined(_old)) return;
    var _balance = variable_struct_get(_account.balances, _type) ?? 0;
    variable_struct_set(_account.balances, _type, _balance + _old);
    variable_struct_remove(_account.balances, _island);
}

function PointShop_Balance(_area, _account = undefined) {
    if (is_undefined(_area)) return 0;
    _account = _account ?? PointShop_Account(false);
    if (is_undefined(_account)) return 0;
    return variable_struct_get(_account.balances, _area) ?? 0;
}

function PointShop_Credit(_area, _value) {
    var _account = PointShop_Account(true);
    var _previous = variable_struct_get(_account.balances, _area) ?? 0;
    variable_struct_set(_account.balances, _area, _previous + _value);
}

function PointShop_CurrentBalance() {
    return PointShop_Balance(PointShop_AreaKey());
}

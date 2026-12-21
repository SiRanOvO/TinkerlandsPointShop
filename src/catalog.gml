// A visit opens the island shop. Regions identify sources, not unlocks.
function PointShop_RegisterCatalogIsland(_account = PointShop_Account(true)) {
    var _key = PointShop_IslandTypeKey(WORLD.islandID);
    var _changed = !variable_struct_exists(_account.catalogTypes, _key);
    var _record = PointShop_IslandTypeRecord(_account, _key, WORLD.islandID);
    // Legacy balances without visit metadata are preserved until that island is loaded.
    PointShop_MergeIslandBalance(_account, WORLD.name, PointShop_AreaKey());
    if (_changed && array_get_index(variable_global_get("__PointShopCoins").catalog.islands, WORLD.islandID) >= 0)
        PointShop_InvalidatePanelCatalog();
    return _record;
}

function PointShop_ItemIndex(_items) {
    var _ids = {};
    for (var _i = 1; _i < array_length(_items); _i++) {
        var _item = _items[_i];
        if (is_array(_item)) variable_struct_set(_ids, _item[1], _item[0]);
    }
    return _ids;
}

function PointShop_CatalogRows() {
    var _account = PointShop_Account(false), _out = [];
    var _visited = _account.catalogTypes;
    var _items = variable_global_get("__DB_ITEM"), _ids = undefined;
    var _catalog = variable_global_get("__PointShopCoins").catalog;
    var _stock = _catalog.offers, _coinAreas = {}, _scale = PointShop_ReadScale();
    var _listings = array_create(_catalog.groups, undefined);
    var _islands = _catalog.islands, _branches = [];
    for (var _i = 0; _i < array_length(_islands); _i++) {
        var _island = _islands[_i], _area = PointShop_IslandTypeKey(_island);
        var _record = variable_struct_get(_visited, _area);
        _branches[_island] = is_undefined(_record)
            ? {key: "preview:" + string(_island), area: undefined}
            : {key: _area, area: _area};
    }
    for (var _i = 0; _i < array_length(_stock); _i++) {
        var _spec = _stock[_i], _branch = _branches[_spec.island];
        var _area = _branch.area;
        // The game or another mod may move an item. Resolve by key once per rebuild on a mismatch.
        var _id = _spec.slot, _row = _id < array_length(_items) ? _items[_id] : undefined;
        if (!is_array(_row) || _row[0] != _id || _row[1] != _spec.item) {
            if (is_undefined(_ids)) _ids = PointShop_ItemIndex(_items);
            _id = variable_struct_get(_ids, _spec.item);
            if (is_undefined(_id)) continue;
        }
        if (!is_undefined(_spec.recipe)) {
            var _recipe = PointShop_RecipeRow(_spec.recipe);
            if (is_undefined(_recipe) || _recipe[1] != _spec.recipeKey) continue;
        }
        // Never share UI prices, wallet bindings or alternate arrays across openings.
        var _offer = {item:_id, recipe:_spec.recipe, area:_area, branchKey:_branch.key,
            island:_spec.island, region:_spec.region, areaName:_spec.areaName, quantity:_spec.quantity,
            price:_scale == @DEFAULT_PRICE_SCALE@ ? _spec.price : PointShop_ScaledPrice(_spec.price, _scale),
            gate:_spec.gate, lockLabel:_spec.lockLabel};
        if (!is_undefined(_spec.gate)) {
            _offer.drawGate = _spec.drawGate;
            if (variable_struct_exists(_spec, "bossName")) _offer.bossName = _spec.bossName;
        }
        // Only the first available source sets the position of a multi-source listing.
        var _group = _spec.group, _first = _listings[_group];
        if (is_undefined(_first)) {
            _listings[_group] = _offer;
            array_push(_out, _offer);
        } else {
            if (!variable_struct_exists(_first, "alternates")) _first.alternates = [];
            array_push(_first.alternates, _offer);
        }
        if (!is_undefined(_area) && !variable_struct_exists(_coinAreas, _area))
            variable_struct_set(_coinAreas, _area, _offer);
    }
    var _areas = variable_struct_get_names(_coinAreas);
    array_sort(_areas, true);
    var _rate = PointShop_TransferLot();
    for (var _i = 0; _i < array_length(_areas); _i++) {
        var _area = _areas[_i];
        var _branch = variable_struct_get(_coinAreas, _area);
        array_push(_out, {area: _area, branchKey: _branch.branchKey, areaName: _branch.areaName,
            island: _branch.island, region: _branch.region, item: "PointShop@point_coin",
            quantity: _rate[0], price: _rate[1], gate: undefined, lockLabel: ["", ""]});
    }
    return _out;
}

function PointShop_ShopQuote(_offer, _account = undefined) {
    var _paths = variable_struct_get(_offer, "alternates");
    if (is_undefined(_paths)) return _offer;
    var _best = _offer, _open = PointShop_GateMet(_offer.gate, _account);
    for (var _i = 0; _i < array_length(_paths); _i++) {
        var _candidate = _paths[_i], _eligible = PointShop_GateMet(_candidate.gate, _account);
        if ((_eligible && !_open) || (_eligible == _open && _candidate.price < _best.price)) {
            _best = _candidate; _open = _eligible;
        }
    }
    return _best;
}

// The default lot keeps the 5:1 transfer cost while redeeming ten coins at once.
function PointShop_TransferLot() { return variable_global_get("__PointShopCoins").transferLot; }

OnModUpdate(function() {
    var _p = MY_PLAYER, _s = variable_global_get("__PointShopCoins");
    if (is_undefined(_s.catalog)) {
        PointShop_UpdateStock(_s, instance_exists(_p) && MINIMAP.initialized);
        if (is_undefined(_s.catalog)) return;
    }
    if (array_length(_s.catalog.nativeLabels)) PointShop_RefreshNativeLabels(_s);
    if (!instance_exists(_p) || _p.isDead || !MINIMAP.initialized || _s.online() || _p.netRegion != WORLD.currentRegion) return;
    var _account = PointShop_Account(true);
    if (_s.catalogWorld == _account && _s.catalogIsland == WORLD.name) return;
    PointShop_EnrollProgression(_account);
    PointShop_RegisterCatalogIsland(_account);
    _s.catalogWorld = _account; _s.catalogIsland = WORLD.name;
});

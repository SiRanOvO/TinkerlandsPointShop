// Visited islands contribute their regions to one shop per native island type.
function PointShop_RegisterCatalogIsland(_account = PointShop_Account(true)) {
    var _key = PointShop_IslandTypeKey(WORLD.islandID);
    var _changed = !variable_struct_exists(_account.catalogTypes, _key);
    var _record = PointShop_IslandTypeRecord(_account, _key, WORLD.islandID);
    // Legacy balances without visit metadata are preserved until that island is loaded.
    PointShop_MergeIslandBalance(_account, WORLD.name, PointShop_AreaKey());
    for (var _r = 0; _r < array_length(WORLD.regions); _r++) {
        if (!is_struct(WORLD.regions[_r])) continue;
        var _region = string(_r);
        if (variable_struct_exists(_record.regions, _region)) continue;
        variable_struct_set(_record.regions, _region, true);
        _changed = true;
    }
    if (_changed && array_get_index(PointShop_CatalogIslands(), WORLD.islandID) >= 0)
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
    var _slots = PointShop_CatalogSlots(), _groups = PointShop_ListingGroups();
    var _stock = PointShop_CatalogStock(), _coinAreas = {}, _scale = PointShop_ReadScale();
    var _listings = array_create(array_length(_stock), undefined);
    var _islands = PointShop_CatalogIslands(), _branches = [];
    for (var _i = 0; _i < array_length(_islands); _i++) {
        var _island = _islands[_i], _area = PointShop_IslandTypeKey(_island);
        var _record = variable_struct_get(_visited, _area);
        _branches[_island] = is_undefined(_record)
            ? {key: "preview:" + string(_island), area: undefined}
            : {key: _area, area: _area, regions: _record.regions};
    }
    for (var _i = 0; _i < array_length(_stock); _i++) {
        var _spec = _stock[_i], _branch = _branches[_spec.island];
        var _area = _branch.area;
        if (!is_undefined(_area) && !variable_struct_exists(_branch.regions, string(_spec.region))) continue;
        // The game or another mod may move an item. Resolve by key once per rebuild on a mismatch.
        var _id = _slots[_i], _row = _id < array_length(_items) ? _items[_id] : undefined;
        if (!is_array(_row) || _row[0] != _id || _row[1] != _spec.item) {
            if (is_undefined(_ids)) _ids = PointShop_ItemIndex(_items);
            _id = variable_struct_get(_ids, _spec.item);
            if (is_undefined(_id)) continue;
        }
        if (!is_undefined(_spec.recipe)) {
            var _recipe = PointShop_RecipeRow(_spec.recipe);
            if (is_undefined(_recipe) || _recipe[1] != _spec.recipeKey) continue;
            variable_struct_remove(_spec, "recipeKey");
        }
        // CatalogStock creates fresh records for this rebuild. Reuse each validated record as its offer.
        var _offer = _spec;
        _offer.area = _area;
        _offer.branchKey = _branch.key;
        _offer.item = _id;
        if (_scale != @DEFAULT_PRICE_SCALE@) _offer.price = PointShop_ScaledPrice(_offer.price, _scale);
        // Only the first available source sets the position of a multi-source listing.
        var _group = _groups[_i], _first = _listings[_group];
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
    var _best = _offer, _open = PointShop_GateMet(_offer.gate, _offer.area, _account);
    for (var _i = 0; _i < array_length(_paths); _i++) {
        var _candidate = _paths[_i], _eligible = PointShop_GateMet(_candidate.gate, _candidate.area, _account);
        if ((_eligible && !_open) || (_eligible == _open && _candidate.price < _best.price)) {
            _best = _candidate; _open = _eligible;
        }
    }
    return _best;
}

// The default lot keeps the 5:1 transfer cost while redeeming ten coins at once.
function PointShop_TransferLot() { return variable_global_get("__PointShopCoins").transferLot; }

function PointShop_RecordDungeonAccess(_record) {
    var _type = _record.typeID;
    if (_type != 0 && _type != 8 && _type != 19 && _type != 20) return;
    var _access = _type == 0 ? "pyramidDungeon" : _type == 8 ? "jungleDungeon" : "dayNightDungeon";
    if (variable_struct_get(_record, _access) == true) return;
    // Entering the native dungeon also confirms access for older saves.
    if (WORLD.currentRegion == (_type == 0 ? 3 : 2)) {
        variable_struct_set(_record, _access, true);
    } else if (WORLD.currentRegion == 0) {
        // Only the original indestructible entrance door counts, not another
        // door nearby or possession of an unused key. The packed chunk data
        // can still show the old lock while the live door has opened.
        var _entrance = _type == 0 ? 880 : _type == 8 ? 792 : _type == 19 ? 1506 : 1508;
        var _at = _type == 0 || _type == 8 ? method(undefined, asset_get_index("world_get_interactable_id_ij")) : undefined;
        with (objInteractableDoor) {
            var _door = id, _data = persistentData;
            if (!is_struct(_data) || _data.interactableID != _entrance || _door.is_locked()) continue;
            // Match the paired stair/vine, not nearby doors using the same asset.
            if (_type == 0 && _at(i, j - 8) != 877) continue;
            if (_type == 8 && _at(i, j - 2) != 1049) continue;
            variable_struct_set(_record, _access, true);
            break;
        }
    }
}

function PointShop_RecordCoralAccess(_record) {
    if (variable_struct_get(_record, "coralUnderwater") == true) return;
    // The native turtle mouth becomes interactive when its four holders
    // are filled. A saved player already in the underwater region has
    // reached the same access milestone without needing to revisit a shrine.
    if (WORLD.currentRegion == 2) {
        _record.coralUnderwater = true;
    } else if (WORLD.currentRegion == 0) {
        with (objInteractableTurtleEntrance) {
            if (!canInteract) continue;
            _record.coralUnderwater = true;
            break;
        }
    }
}

function PointShop_RecordGhostWeaponAccess(_record) {
    if (WORLD.currentRegion != 0 || variable_struct_get(_record, "ghostWeaponChest") == true) return;
    var _at = method(undefined, asset_get_index("world_get_interactable_id_ij"));
    with (objInteractableDoor) {
        var _door = id, _data = persistentData;
        if (!is_struct(_data) || _data.interactableID != 794 || _door.is_locked()) continue;
        // The observed town room has two weapon chests five cells north of
        // this door. Other Ghostlands rooms reuse the same native door ID.
        if (_at(i - 1, j - 5) != 3 || _at(i + 1, j - 5) != 3) continue;
        _record.ghostWeaponChest = true;
        break;
    }
}

function PointShop_RecordHiveEggChestAccess(_record) {
    if (variable_struct_get(_record, "hiveEggChest") == true) return;
    // The reusable egg chest and the natural locked shell are different IDs.
    with (objInteractableChest) {
        if (!is_struct(persistentData) || persistentData.interactableID != 1761 || (persistentData.lockItem ?? 0) > 0) continue;
        _record.hiveEggChest = true;
        break;
    }
}

OnModUpdate(function() {
    var _p = MY_PLAYER, _s = variable_global_get("__PointShopCoins");
    if (!instance_exists(_p) || _p.isDead || !MINIMAP.initialized || _s.online() || _p.netRegion != WORLD.currentRegion) return;
    var _account = PointShop_Account(true);
    var _record = variable_struct_get(_account.catalogTypes, PointShop_IslandTypeKey(WORLD.islandID));
    if (is_undefined(_record) || _s.catalogWorld != _account || _s.catalogIsland != WORLD.name) {
        PointShop_EnrollProgression(_account);
        _record = PointShop_RegisterCatalogIsland(_account);
        _s.catalogWorld = _account; _s.catalogIsland = WORLD.name;
    }
    if (_record.typeID == 12) PointShop_RecordCoralAccess(_record);
    else if (_record.typeID == 11) PointShop_RecordGhostWeaponAccess(_record);
    else if (_record.typeID == 26 && (WORLD.currentRegion == 2 || WORLD.currentRegion == 3)) PointShop_RecordHiveEggChestAccess(_record);
    else if (_record.typeID == 38 && WORLD.currentRegion == 2) _record.factoryInterior = true;
    else PointShop_RecordDungeonAccess(_record);
});

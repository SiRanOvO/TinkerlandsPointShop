// Visited islands contribute their regions to one shop per native island type.
function PointShop_RegisterCatalogIsland() {
    var _account = PointShop_Account(true);
    var _key = PointShop_IslandTypeKey(WORLD.islandID);
    var _record = PointShop_IslandTypeRecord(_account, _key, WORLD.islandID);
    // Legacy balances without visit metadata are preserved until that island is loaded.
    PointShop_MergeIslandBalance(_account, WORLD.name, PointShop_AreaKey());
    for (var _r = 0; _r < array_length(WORLD.regions); _r++) {
        if (is_struct(WORLD.regions[_r])) variable_struct_set(_record.regions, string(_r), true);
    }
    return _record;
}

function PointShop_CatalogRows() {
    var _account = PointShop_Account(false), _out = [];
    var _visited = _account.catalogTypes;
    var _items = variable_global_get("__DB_ITEM"), _ids = {};
    for (var _i = 1; _i < array_length(_items); _i++) {
        var _item = _items[_i];
        if (is_array(_item)) variable_struct_set(_ids, _item[1], _item[0]);
    }
    var _stock = PointShop_CatalogStock(), _coinAreas = {}, _listings = {};
    for (var _i = 0; _i < array_length(_stock); _i++) {
        var _spec = _stock[_i], _id = variable_struct_get(_ids, _spec.item);
        if (is_undefined(_id)) continue;
        if (!is_undefined(_spec.recipe)) {
            var _recipe = PointShop_RecipeRow(_spec.recipe);
            if (is_undefined(_recipe) || _recipe[1] != _spec.recipeKey) continue;
        }
        var _area = PointShop_IslandTypeKey(_spec.island);
        var _record = variable_struct_get(_visited, _area);
        if (is_undefined(_record)) {
            _out = PointShop_AddListing(_out, _listings, PointShop_CatalogOffer(_spec, _id, undefined));
            continue;
        }
        if (!variable_struct_exists(_record.regions, string(_spec.region))) continue;
        var _offer = PointShop_CatalogOffer(_spec, _id, _area);
        _out = PointShop_AddListing(_out, _listings, _offer);
        if (!variable_struct_exists(_coinAreas, _area)) variable_struct_set(_coinAreas, _area, _offer);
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

function PointShop_AddListing(_out, _listings, _offer) {
    var _key = _offer.branchKey + "|" + string(_offer.item) + ":" + string(_offer.recipe ?? "");
    var _first = variable_struct_get(_listings, _key);
    if (is_undefined(_first)) {
        variable_struct_set(_listings, _key, _offer);
        array_push(_out, _offer);
    } else {
        if (!variable_struct_exists(_first, "alternates")) _first.alternates = [];
        array_push(_first.alternates, _offer);
    }
    return _out;
}

function PointShop_ShopQuote(_offer) {
    var _paths = variable_struct_get(_offer, "alternates");
    if (is_undefined(_paths)) return _offer;
    var _best = _offer, _open = PointShop_GateMet(_offer.gate, _offer.area);
    for (var _i = 0; _i < array_length(_paths); _i++) {
        var _candidate = _paths[_i], _eligible = PointShop_GateMet(_candidate.gate, _candidate.area);
        if ((_eligible && !_open) || (_eligible == _open && _candidate.price < _best.price)) {
            _best = _candidate; _open = _eligible;
        }
    }
    return _best;
}

// The default lot keeps the 5:1 transfer cost while redeeming ten coins at once.
function PointShop_TransferLot() { return variable_global_get("__PointShopCoins").transferLot; }

function PointShop_CatalogOffer(_spec, _id, _area) {
    var _key = _area ?? ("preview:" + string(_spec.island));
    return {area: _area, branchKey: _key, island: _spec.island, region: _spec.region,
        areaName: _spec.areaName,
        item: _id, recipe: _spec.recipe, quantity: _spec.quantity, price: PointShop_ScaledPrice(_spec.price),
        gate: _spec.gate, lockLabel: _spec.lockLabel};
}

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
        for (var _i = 0; _i < instance_number(objInteractableDoor); _i++) {
            var _door = instance_find(objInteractableDoor, _i);
            var _data = _door.persistentData;
            if (!is_struct(_data) || _data.interactableID != _entrance || _door.is_locked()) continue;
            // Match the paired stair/vine, not nearby doors using the same asset.
            if (_type == 0 && _at(_door.i, _door.j - 8) != 877) continue;
            if (_type == 8 && _at(_door.i, _door.j - 2) != 1049) continue;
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
        for (var _i = 0; _i < instance_number(objInteractableTurtleEntrance); _i++) {
            if (!instance_find(objInteractableTurtleEntrance, _i).canInteract) continue;
            _record.coralUnderwater = true;
            break;
        }
    }
}

function PointShop_RecordGhostWeaponAccess(_record) {
    if (WORLD.currentRegion != 0 || variable_struct_get(_record, "ghostWeaponChest") == true) return;
    var _at = method(undefined, asset_get_index("world_get_interactable_id_ij"));
    for (var _i = 0; _i < instance_number(objInteractableDoor); _i++) {
        var _door = instance_find(objInteractableDoor, _i), _data = _door.persistentData;
        if (!is_struct(_data) || _data.interactableID != 794 || _door.is_locked()) continue;
        // The observed town room has two weapon chests five cells north of
        // this door. Other Ghostlands rooms reuse the same native door ID.
        if (_at(_door.i - 1, _door.j - 5) != 3 || _at(_door.i + 1, _door.j - 5) != 3) continue;
        _record.ghostWeaponChest = true;
        break;
    }
}

function PointShop_RecordHiveEggChestAccess(_record) {
    if (variable_struct_get(_record, "hiveEggChest") == true) return;
    // The reusable egg chest and the natural locked shell are different IDs.
    for (var _i = 0; _i < instance_number(objInteractableChest); _i++) {
        var _chest = instance_find(objInteractableChest, _i), _data = _chest.persistentData;
        if (!is_struct(_data) || _data.interactableID != 1761 || (_data.lockItem ?? 0) > 0) continue;
        _record.hiveEggChest = true;
        return;
    }
}

OnModUpdate(function() {
    var _p = MY_PLAYER, _s = variable_global_get("__PointShopCoins");
    if (!instance_exists(_p) || _p.isDead || !MINIMAP.initialized || _s.online() || _p.netRegion != WORLD.currentRegion) return;
    var _account = PointShop_Account(true);
    var _record = variable_struct_get(_account.catalogTypes, PointShop_IslandTypeKey(WORLD.islandID));
    if (is_undefined(_record) || _s.catalogWorld != _account || _s.catalogIsland != WORLD.name) {
        _record = PointShop_RegisterCatalogIsland();
        _s.catalogWorld = _account; _s.catalogIsland = WORLD.name;
    }
    if (_record.typeID == 12) PointShop_RecordCoralAccess(_record);
    else if (_record.typeID == 11) PointShop_RecordGhostWeaponAccess(_record);
    else if (_record.typeID == 26 && (WORLD.currentRegion == 2 || WORLD.currentRegion == 3)) PointShop_RecordHiveEggChestAccess(_record);
    else if (_record.typeID == 38 && WORLD.currentRegion == 2) _record.factoryInterior = true;
    else PointShop_RecordDungeonAccess(_record);
});

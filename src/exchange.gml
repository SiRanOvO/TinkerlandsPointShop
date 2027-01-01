function PointShop_CanTrade(_s, _p) {
    return instance_exists(_p) && !_p.isDead && MINIMAP.initialized && !_s.online()
        && _p.netRegion == WORLD.currentRegion;
}

function PointShop_IsBlueprint(_item) {
    return is_numeric(_item) && variable_global_get("__DB_ITEM")[_item][1] == "recipe_blueprint";
}

function PointShop_RecipeRow(_id) {
    if (!is_numeric(_id) || _id <= 0 || floor(_id) != _id) return undefined;
    var _recipes = variable_global_get("__DB_RECIPE");
    if (_id >= array_length(_recipes)) return undefined;
    var _row = _recipes[_id];
    if (!is_array(_row) || _row[0] != _id || _row[6] != false || !is_array(_row[4])) return undefined;
    return _row;
}

// Earlier versions saved just recipeID. The native description also reads
// mapchart. Fill the missing field in place, preserving other instance data.
function PointShop_RestoreBlueprint(_id, _data) {
    if (!is_struct(_data) || variable_struct_exists(_data, "mapchart")) return;
    var _recipe = variable_struct_get(_data, "recipeID");
    if (!is_undefined(PointShop_RecipeRow(_recipe)) && PointShop_IsBlueprint(_id)) _data.mapchart = undefined;
}

function PointShop_RestoreBlueprints(_bag) {
    var _list = method(undefined, asset_get_index("container_get_item_list"))(_bag);
    for (var _i = 0; _i < ds_list_size(_list); _i++) {
        var _item = _list[| _i];
        PointShop_RestoreBlueprint(Item.GetProperty(_item, E_ITEM_DATA.id), Item.GetProperty(_item, E_ITEM_DATA.data));
    }
}

function PointShop_DeliverBlueprint(_bag, _p, _baseItem, _recipe) {
    var _width = method(undefined, asset_get_index("container_get_grid_width"));
    var _height = method(undefined, asset_get_index("container_get_grid_height"));
    var _insert = method(undefined, asset_get_index("container_item_add_position"));
    var _w = _width(_bag), _h = _height(_bag);
    for (var _j = 0; _j < _h; _j++) for (var _i = 0; _i < _w; _i++) {
        if (!is_undefined(Container.GetItem(_bag, _i, _j))) continue;
        // The native tooltip reads ItemData.mapchart even for recipe blueprints.
        var _itemData = method(undefined, asset_get_index("ItemData"));
        var _data = new _itemData();
        _data.recipeID = _recipe;
        _insert(_i, _j, _baseItem, _bag, 1, 0, _data, false);
        var _entry = Container.GetItem(_bag, _i, _j);
        if (!is_undefined(_entry) && Item.GetData(_entry, "recipeID") == _recipe) return {status: "ok", bag: 1, ground: 0};
        return {status: "delivery_failed", bag: 0, ground: 0};
    }
    var _drop = Item.CreateRecipe(_p.x, _p.y, _recipe);
    if (!instance_exists(_drop) || _drop.itemID != _baseItem || _drop.itemData.recipeID != _recipe)
        return {status: "delivery_failed", bag: 0, ground: 0};
    return {status: "ok", bag: 0, ground: 1};
}

function PointShop_DeliverItem(_bag, _p, _item, _quantity) {
    var _count = method(undefined, asset_get_index("container_count_item"));
    var _add = method(undefined, asset_get_index("container_item_add"));
    var _before = _count(_bag, _item);
    _add(_item, _bag, _quantity);
    var _inserted = _count(_bag, _item) - _before;
    var _remaining = _quantity - _inserted;
    if (_remaining > 0) Item.Create(_p.x, _p.y, _item, _remaining);
    return {status: "ok", bag: _inserted, ground: _remaining};
}

// Internal fulfillment for resolved stock offers; the catalog determines the
// area, item, amount and price. It must not be fed editable UI values directly.
function PointShop_Exchange(_area, _item, _quantity, _cost, _gate = undefined, _recipe = undefined) {
    if (_quantity <= 0 || _quantity != floor(_quantity) || _cost <= 0 || _cost != floor(_cost)
        || (_item == "PointShop@point_coin" && _cost <= _quantity)) return {status: "invalid_offer", bag: 0, ground: 0};
    var _p = MY_PLAYER, _s = variable_global_get("__PointShopCoins");
    if (!PointShop_CanTrade(_s, _p)) return {status: "unavailable", bag: 0, ground: 0};
    var _account = PointShop_Account(false);
    if (!PointShop_GateMet(_gate, _account)) return {status: "locked", bag: 0, ground: 0};
    var _balance = PointShop_Balance(_area, _account);
    if (_balance < _cost) return {status: "insufficient_points", bag: 0, ground: 0};

    var _bag = variable_global_get("__INVENTORY");
    var _delivered;
    if (PointShop_IsBlueprint(_item)) {
        if (_quantity != 1 || is_undefined(PointShop_RecipeRow(_recipe))) return {status: "invalid_offer", bag: 0, ground: 0};
        _delivered = PointShop_DeliverBlueprint(_bag, _p, _item, _recipe);
    } else {
        if (!is_undefined(_recipe)) return {status: "invalid_offer", bag: 0, ground: 0};
        _delivered = PointShop_DeliverItem(_bag, _p, _item, _quantity);
    }
    if (_delivered.status == "ok") variable_struct_set(_account.balances, _area, _balance - _cost);
    return _delivered;
}

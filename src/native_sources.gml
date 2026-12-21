// Read the in-memory native tables. No callbacks are run and no loot table is modified.
function PointShop_NativeRow(_rows, _id) {
    if (!is_numeric(_id) || _id <= 0 || _id >= array_length(_rows)) return undefined;
    var _row = _rows[_id];
    return is_array(_row) && _row[0] == _id ? _row : undefined;
}

function PointShop_SourceRow(_scan, _table, _key, _hint) {
    var _db = variable_struct_get(_scan.tables, _table);
    var _row = PointShop_NativeRow(_db.rows, _hint);
    if (!is_undefined(_row) && _row[1] == _key) return _row;
    // Reordered table. Do not treat a new occupant of the old slot as the same source.
    if (is_undefined(_db.index)) _db.index = PointShop_ItemIndex(_db.rows);
    return PointShop_NativeRow(_db.rows, variable_struct_get(_db.index, _key));
}

function PointShop_RecipeProduct(_scan, _id) {
    var _db = _scan.tables.RECIPE, _row = PointShop_NativeRow(_db.rows, _id);
    if (is_undefined(_row) || _row[_db.fields.unlockable] != false || !is_array(_row[_db.fields.recipe]))
        return undefined;
    return _row[_db.fields.product];
}

function PointShop_LootProduct(_scan, _target, _ref, _soul = false) {
    var _db = _scan.tables.ITEM;
    if (_ref == _scan.dbRecipe) {
        var _product = PointShop_RecipeProduct(_scan, _target);
        var _item = PointShop_NativeRow(_db.rows, _product);
        if (is_undefined(_item) || _scan.reward[_product] || _item[_db.fields.implementation] == false) return undefined;
        return {key:"blueprint:" + _scan.tables.RECIPE.rows[_target][1],
                product:_product, recipe:_target, kind:_item[_db.fields.type]};
    }
    if (_ref != _scan.dbItem || !is_numeric(_target) || _target <= 0 || _target >= array_length(_db.rows)
        || _scan.reward[_target]) return undefined;
    var _cached = _scan.products[_target];
    if (!_soul && !is_undefined(_cached)) return is_struct(_cached) ? _cached : undefined;
    var _row = _db.rows[_target];
    if (!is_array(_row) || _row[0] != _target || _row[_db.fields.implementation] == false) return undefined;
    var _type = _row[_db.fields.type];
    // Most nested treasure rows are materials or potions, shared across many chests.
    if (!_soul && ((_type != "Summon" && array_get_index(_scan.policy.types, _type) < 0)
        || (_type == "Usable" && !_scan.listed[_target] && !variable_struct_exists(_scan.policy.growth, _row[1])))) {
        _scan.products[_target] = false;
        return undefined;
    }
    var _out = {key:_row[1], product:_target, recipe:undefined, kind:_type};
    if (!_soul) _scan.products[_target] = _out;
    return _out;
}

// Nested entries have weights, including valid native 0/0 quantity markers.
// At the top level, a real roll must have a positive maximum quantity.
function PointShop_PoolProducts(_scan, _id, _path) {
    var _db = _scan.tables.ITEM_POOL, _row = PointShop_NativeRow(_db.rows, _id);
    if (is_undefined(_row)) return [];
    var _cache = _scan.pools[_id];
    if (!is_undefined(_cache)) return _cache;
    var _link = "|" + string(_id) + "|";
    if (string_pos(_link, _path) > 0) return [];
    var _entries = _row[_db.fields.items], _out = [], _leaf = true;
    if (!is_array(_entries)) return _out;
    for (var _i = 0; _i < array_length(_entries); _i++) {
        var _e = _entries[_i];
        if (_e[1] <= 0) continue;
        if (_e[4] == _scan.dbPool) {
            _leaf = false;
            var _more = PointShop_PoolProducts(_scan, _e[0], _path + _link);
            if (array_length(_more)) _out = array_concat(_out, _more);
        } else {
            var _item = PointShop_LootProduct(_scan, _e[0], _e[4]);
            if (!is_undefined(_item)) array_push(_out, _item);
        }
    }
    // Only roots and leaves are independent of cycle cuts higher up the path.
    if (_leaf || _path == "") _scan.pools[_id] = _out;
    return _out;
}

function PointShop_ReadRolls(_scan, _out, _entries, _soul = false) {
    if (!is_array(_entries)) return;
    for (var _i = 0; _i < array_length(_entries); _i++) {
        var _e = _entries[_i];
        if (!is_array(_e) || array_length(_e) < 5 || _e[1] <= 0 || _e[3] <= 0) continue;
        var _pool = _e[4] == _scan.dbPool;
        var _items = _pool ? PointShop_PoolProducts(_scan, _e[0], "")
                           : [PointShop_LootProduct(_scan, _e[0], _e[4], _soul)];
        for (var _j = 0; _j < array_length(_items); _j++) {
            var _item = _items[_j];
            if (is_undefined(_item)) continue;
            var _old = variable_struct_get(_out, _item.key);
            if (!is_undefined(_old) && _old.roll >= _e[1]) continue;
            variable_struct_set(_out, _item.key, {item:_item, roll:_e[1], pool:_pool, soul:_soul});
        }
    }
}

function PointShop_ReadSource(_scan, _table, _row) {
    var _out = {}, _f = variable_struct_get(_scan.tables, _table).fields;
    if (_table == "NPC") {
        var _shop = _row[_f.shop];
        if (is_array(_shop)) for (var _i = 0; _i < array_length(_shop); _i++) {
            var _e = _shop[_i], _item = PointShop_LootProduct(_scan, _e[0], _e[1]);
            if (!is_undefined(_item))
                variable_struct_set(_out, _item.key, {item:_item, roll:1, pool:false, soul:false});
        }
    } else {
        PointShop_ReadRolls(_scan, _out, _row[_table == "QUEST" ? _f.reward : _f.loot]);
        if (_table == "MOB" && _row[_f.boss]) {
            PointShop_ReadRolls(_scan, _out, _row[_f.loot_hard_difficulty]);
            PointShop_ReadRolls(_scan, _out, _row[_f.soul_loot], true);
        }
    }
    return _out;
}

function PointShop_SourcePrice(_scan, _source, _drop) {
    var _item = _drop.item, _rule = _scan.policy.price, _roll = _drop.roll;
    var _base = variable_struct_get(_scan.policy.growth, _item.key);
    if (!is_undefined(_base)) {
        if (_source == "growth_object") _base -= _rule.wildDiscount;
    } else {
        if (_source == "boss") {
            _base = _rule.boss[_roll < _rule.bossCut ? 0 : _roll < 1 ? 1 : _drop.pool ? 2 : 3];
            if (_drop.soul) _base = max(_rule.soulFloor, _base);
        } else if (_source == "land_drop") {
            var _cuts = _rule.landCuts;
            _base = _rule.land[_roll < _cuts[0] ? 0 : _roll <= _cuts[0] ? 1 : _roll <= _cuts[1] ? 2 : 3];
        } else {
            _base = variable_struct_get(_rule, _source);
        }
        _base += variable_struct_get(_rule.utility, _item.kind) ?? 0;
        if (!is_undefined(_item.recipe)) _base -= _rule.blueprintDiscount;
    }
    return _base * @DEFAULT_PRICE_SCALE@;
}

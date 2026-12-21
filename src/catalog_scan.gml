// A launch owns one immutable set of prices and source identities. Wallets,
// visits, discounts and alternative prices remain specific to each opening.
function PointShop_IndexIslands(_w, _s) {
    var _db = _w.tables.ISLAND, _known = _w.policy.known, _labels = PointShop_CatalogIslandLabels();
    var _routes = PointShop_WalletRoutes(), _branches = PointShop_CatalogIslands();
    var _n = array_length(_db.rows);
    _s.islandLabels = array_create(_n, undefined);
    _s.typeKeys = array_create(_n, undefined);
    _s.walletRoutes = array_create(_n, undefined);
    _w.actual = array_create(array_length(_known), undefined);
    _w.islands = array_create(_n, undefined);
    for (var _id = 0; _id < _n; _id++) {
        var _r = _db.rows[_id];
        if (!is_array(_r) || _r[0] != _id || !is_string(_r[1])) continue;
        var _previous = array_get_index(_known, _r[1]);
        var _reward = _r[_db.fields.item_list_reward];
        if (is_numeric(_reward) && _reward > 0) _w.reward[_reward] = true;
        if (_previous >= 0) {
            _w.actual[_previous] = _id;
            _s.typeKeys[_id] = "type:" + string(_previous);
            _s.islandLabels[_id] = _labels[_previous];
            if (array_get_index(_branches, _previous) < 0) continue;
        } else {
            // Unseen native branches cannot reuse a removed island's account.
            _s.typeKeys[_id] = "native:" + _r[1];
            if (is_undefined(_r[_db.fields.mapgen]) || !is_array(_r[_db.fields.item_list])) continue;
            var _name = _r[_db.fields.name];
            if (!is_string(_name) || _name == "") continue;
            _s.islandLabels[_id] = [_name, _name];
            array_push(_w.nativeLabels, _id);
        }
        var _list = _r[_db.fields.item_list], _members = {};
        if (is_array(_list)) for (var _i = 0; _i < array_length(_list); _i++) {
            var _item = _list[_i][0];
            if (is_numeric(_item)) {
                _w.listed[_item] = true;
                variable_struct_set(_members, string(_item), true);
            }
        }
        _w.islands[_id] = {id:_id, checklist:_list, name:_s.islandLabels[_id],
                            members:_members, present:{}, reviewed:{}, additions:{}, additional:[]};
    }
    for (var _i = 0; _i < array_length(_routes); _i++) {
        if (is_undefined(_routes[_i]) || is_undefined(_w.actual[_i])) continue;
        _s.walletRoutes[_w.actual[_i]] = _w.actual[_routes[_i]];
    }
}

function PointShop_StartScan(_s) {
    var _w = {policy:PointShop_NativePolicy(), tables:{}, rules:PointShop_SourceRules(),
        base:PointShop_CatalogStock(), groups:PointShop_ListingGroups(), slots:PointShop_CatalogSlots(),
        dbItem:asset_get_index("db_item"), dbRecipe:asset_get_index("db_recipe"), dbPool:asset_get_index("db_item_pool"),
        references:{}, sources:{}, nativeLabels:[], sites:PointShop_SurveyedSites(), extra:[], queue:{}, omit:{}, cursor:0, stage:-1, duration:0, peak:0, steps:0};
    var _names = ["ITEM","ISLAND","RECIPE","COOK","LOOT","MOB","ITEM_POOL","FISH","QUEST","NPC","INTERACTABLE","BIOME","MOB_POOL"];
    for (var _i = 0; _i < array_length(_names); _i++) {
        var _name = _names[_i];
        variable_struct_set(_w.tables, _name, {rows:variable_global_get("__DB_" + _name),
            fields:variable_global_get("__STR_E_" + _name + "_DATA"), index:undefined});
    }
    var _len = array_length(_w.tables.ITEM.rows);
    _w.pools = array_create(array_length(_w.tables.ITEM_POOL.rows), undefined);
    _w.products = array_create(_len, undefined);
    _w.listed = array_create(_len, false);
    _w.reward = array_create(_len, false);
    _w.craft = array_create(_len, false);
    _w.lockedRecipe = array_create(_len,false);
    _w.groupCount = array_length(_w.base);
    _w.active = array_create(array_length(_w.base), false);
    _w.blueprint = PointShop_SourceRow(_w, "ITEM", "recipe_blueprint", _w.policy.blueprint);
    var _omit = PointShop_SurveyExclusions();
    for (var _i=0;_i<array_length(_omit);_i++) variable_struct_set(_w.omit,_omit[_i][0],_omit[_i][1]);
    PointShop_IndexIslands(_w, _s);
    return _w;
}

function PointShop_PrepareOffers(_w) {
    var _end = min(_w.cursor + 64, array_length(_w.base));
    for (var _i = _w.cursor; _i < _end; _i++) {
        var _spec = _w.base[_i], _real = _w.actual[_spec.island];
        if (is_undefined(_real)) { _spec.island = -1; continue; }
        _spec.island = _real;
        _spec.group = _w.groups[_i];
        _spec.slot = _w.slots[_i];
        var _key = is_undefined(_spec.recipe) ? _spec.item : "blueprint:" + _spec.recipeKey;
        variable_struct_set(_w.islands[_real].reviewed, _key, _spec.group);
    }
    _w.cursor = _end;
    if (_end == array_length(_w.base)) { _w.stage = 0; _w.cursor = 0; }
}

function PointShop_MarkCraft(_w, _value) {
    if (is_string(_value)) {
        // A coexisting mod can register its own recipe output by string key.
        var _slot = ds_map_find_value(variable_global_get("__DICTIONARY_DB_ITEM__"), _value);
        var _r = PointShop_NativeRow(_w.tables.ITEM.rows, _slot);
        if (is_undefined(_r) || _r[1] != _value) return;
        _value = _slot;
    }
    if (is_numeric(_value) && _value > 0 && _value < array_length(_w.craft)) _w.craft[_value] = true;
}

function PointShop_CanAdd(_w, _island, _kind, _drop) {
    var _p = _drop.item;
    if (_island.id != _w.actual[0] && array_get_index(_w.policy.mainOnly, _p.key) >= 0) return false;
    if (is_undefined(_p.recipe) && _w.craft[_p.product]) return false;
    if (!is_undefined(_p.recipe) && is_undefined(_w.blueprint)) return false;
    if (_kind == "npc") return _p.kind == "Pet" || _p.kind == "Mount";
    if (_drop.soul) return _kind == "boss";
    if (array_get_index(_w.policy.types, _p.kind) < 0) return false;
    if (_p.kind == "Usable" || _p.kind == "Throwable" || _p.kind == "Tool")
        return variable_struct_exists(_island.members, string(_p.product));
    return true;
}

function PointShop_Remember(_w, _island, _drop, _source, _reference) {
    var _item = _drop.item, _recipe = _item.recipe;
    var _isBP = !is_undefined(_recipe);
    var _spec = {island:_island.id, areaName:_island.name, region:_reference.region, quantity:1,
        item:_isBP ? "recipe_blueprint" : _item.key, slot:_isBP ? _w.blueprint[0] : _item.product,
        recipe:_recipe, gate:_reference.gate, lockLabel:_reference.lockLabel,
        price:PointShop_SourcePrice(_w, _source, _drop)};
    if (_isBP) _spec.recipeKey = _w.tables.RECIPE.rows[_recipe][1];
    if (!is_undefined(_spec.gate)) _spec.drawGate = _reference.drawGate;
    if (variable_struct_exists(_reference, "bossName")) _spec.bossName = _reference.bossName;
    // Independent routes share a card. A locked Boss offer cannot displace
    // an open chest, and repeated rolls must not create duplicate cards.
    var _group = variable_struct_get(_island.additions, _item.key);
    if (is_undefined(_group)) {
        var _prior = variable_struct_get(_island.reviewed, _item.key);
        _group = {id:is_undefined(_prior) ? _w.groupCount++ : _prior, paths:{}};
        variable_struct_set(_island.additions, _item.key, _group);
    }
    var _gate = is_undefined(_spec.gate) ? "open" : _spec.drawGate;
    var _same = variable_struct_get(_group.paths, _gate);
    if (!is_undefined(_same)) {
        _same.price = min(_same.price, _spec.price);
        return;
    }
    variable_struct_set(_group.paths, _gate, _spec);
    _spec.group = _group.id;
    variable_struct_set(_island.present, string(_item.product), true);
    array_push(_island.additional, _spec);
}

function PointShop_ApplySource(_w, _rule) {
    var _table = _rule[0], _key = _rule[1], _kind = _rule[2], _indices = _rule[3];
    var _ref = array_length(_indices)>0 ? _w.base[_indices[0]] : _rule[6];
    if (_ref.island < 0) return;
    var _island = _w.islands[_ref.island], _tag = _table + ":" + _key;
    variable_struct_set(_w.references, _tag, {kind:_kind, spec:_ref});
    var _all = variable_struct_get(_w.sources, _tag);
    if (is_undefined(_all)) {
        var _r = PointShop_SourceRow(_w, _table, _key, _rule[5]);
        if (is_undefined(_r)) return;
        if (_table == "MOB" && (_r[_w.tables.MOB.fields.boss] == true) != (_kind == "boss")) return;
        _all = PointShop_ReadSource(_w, _table, _r);
        variable_struct_set(_w.sources, _tag, _all);
    }
    var _approved = {};
    for (var _i = 0; _i < array_length(_indices); _i++) {
        var _id = _indices[_i], _spec = _w.base[_id];
        var _bp = !is_undefined(_spec.recipe);
        var _name = _bp ? "blueprint:" + _spec.recipeKey : _spec.item;
        variable_struct_set(_approved, _name, true);
        if (_w.active[_id]) continue;
        var _entry = variable_struct_get(_all, _name);
        if (is_undefined(_entry)) continue;
        var _product = _entry.item.product;
        if (_bp) {
            if (is_undefined(_w.blueprint)) continue;
            _spec.recipe = _entry.item.recipe;
            _spec.slot = _w.blueprint[0];
        } else {
            if (_w.craft[_product] && array_get_index(_w.policy.craftExceptions, _spec.item) < 0) continue;
            _spec.slot = _product;
        }
        _spec.price = PointShop_SourcePrice(_w, _kind, _entry);
        _w.active[_id] = true;
        variable_struct_set(_island.present, string(_product), true);
    }
    if (_kind == "growth_object") return;
    if (_kind == "growth_fishing") _kind = "fishing_treasure";
    var _keys = variable_struct_get_names(_all);
    for (var _j = 0; _j < array_length(_keys); _j++) {
        var _key = _keys[_j];
        if (variable_struct_exists(_approved, _key) || array_get_index(_rule[4], _key) >= 0) continue;
        var _drop = variable_struct_get(_all, _key);
        if (PointShop_CanAdd(_w, _island, _kind, _drop))
            PointShop_Remember(_w, _island, _drop, _kind, _ref);
    }
}

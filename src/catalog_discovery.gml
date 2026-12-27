// The island checklist identifies the shop. Demand a positive native source too:
// an unfinished row or a full-collection prize must not become a free-standing offer.
function PointShop_Unmatched(_w) {
    _w.missing = 0;
    for (var _i = 0; _i < array_length(_w.islands); _i++) {
        var _island = _w.islands[_i];
        if (is_undefined(_island) || !is_array(_island.checklist)) continue;
        for (var _j = 0; _j < array_length(_island.checklist); _j++) {
            var _id = _island.checklist[_j][0];
            var _row = PointShop_NativeRow(_w.tables.ITEM.rows, _id);
            if (is_undefined(_row) || _w.reward[_id] || variable_struct_exists(_island.present, string(_id))) continue;
            if (_w.craft[_id] && !_w.lockedRecipe[_id]) continue;
            if (array_get_index(_w.policy.types, _row[_w.tables.ITEM.fields.type]) < 0) continue;
            if (_i != _w.actual[0] && array_get_index(_w.policy.mainOnly, _row[1]) >= 0) continue;
            if (_w.missing == 0) {
                _w.targets = array_create(array_length(_w.craft), undefined);
                _w.checkTables = ["MOB", "MOB", "LOOT", "FISH", "QUEST"];
                _w.checkIndex = 0;
            }
            var _owners = _w.targets[_id] ?? [];
            array_push(_owners, _i);
            _w.targets[_id] = _owners;
            _w.missing++;
        }
    }
}

function PointShop_FromChecklist(_w, _table, _row) {
    var _db = _w.tables.MOB, _boss = _table == "MOB" && _row[_db.fields.boss] == true;
    if (_boss && string_pos("minion_", _row[1]) == 1) return;
    var _tag = _table + ":" + _row[1];
    var _kind = _boss ? "boss" : _table == "MOB" ? "land_drop" : _table == "FISH" ? "fishing_treasure" : "chest";
    var _ref = variable_struct_get(_w.sources, _tag);
    if (!is_undefined(_ref) && _ref.kind != "growth_fishing") _kind = _ref.kind;
    var _entries = is_undefined(_ref) ? undefined : _ref.entries;
    if (is_undefined(_entries)) _entries = PointShop_ReadSource(_w, _table, _row);
    var _keys = variable_struct_get_names(_entries), _linked = undefined, _parent = undefined;
    for (var _i = 0; _i < array_length(_keys); _i++) {
        var _d = variable_struct_get(_entries, _keys[_i]);
        var _targets = _w.targets[_d.item.product];
        if (is_undefined(_targets)) continue;
        for (var _j = 0; _j < array_length(_targets); _j++) {
            var _island = _w.islands[_targets[_j]], _id = string(_d.item.product);
            if (variable_struct_exists(_island.present, _id)) continue;
            if (!PointShop_CanAdd(_w, _island, _kind, _d)) continue;
            if (is_undefined(_parent)) {
                _parent = {region:0, gate:undefined};
                if (!is_undefined(_ref) && !is_undefined(_ref.spec.gate)) _parent = _ref.spec;
                else if (_boss) {
                    _parent.gate = {bosses:[_row[1]], drawGate:"mob:" + _row[1],
                                    bossName:_row[0], lockLabel:["",""]};
                }
            }
            PointShop_Remember(_w, _island, _d, _kind, _parent);
            _w.missing--;
            if (_boss && is_undefined(_ref)) {
                if (is_undefined(_linked)) _linked = {};
                variable_struct_set(_linked, string(_island.id), _island);
            }
        }
    }
    // A newly linked boss also has rewards outside item_list (e.g. soul and pet).
    if (is_undefined(_linked)) return;
    var _ids = variable_struct_get_names(_linked);
    for (var _i = 0; _i < array_length(_ids); _i++) {
        var _island = variable_struct_get(_linked, _ids[_i]);
        for (var _j = 0; _j < array_length(_keys); _j++) {
            var _d = variable_struct_get(_entries, _keys[_j]);
            if (PointShop_CanAdd(_w, _island, "boss", _d))
                PointShop_Remember(_w, _island, _d, "boss", _parent);
        }
    }
}

function PointShop_MatchChecklist(_w) {
    // Find Boss dependencies before considering ungated sources.
    var _tables = _w.checkTables;
    var _table = _tables[_w.checkIndex], _db = variable_struct_get(_w.tables, _table);
    var _end = min(_w.cursor + 16, array_length(_db.rows));
    while (_w.cursor < _end) {
        var _row = _db.rows[_w.cursor++];
        if (!is_array(_row) || !is_numeric(_row[0]) || _row[0] <= 0) continue;
        if (_table == "MOB" && (_row[_db.fields.boss] == true) != (_w.checkIndex == 0)) continue;
        PointShop_FromChecklist(_w, _table, _row);
        break;
    }
    if (_w.cursor >= array_length(_db.rows)) { _w.checkIndex++; _w.cursor = 0; }
    if (!_w.missing) return true;
    if (_w.checkIndex < array_length(_tables)) return false;
    // Leave a precise diagnostic for future scripted loot, with no in-game popup.
    for (var _i = 0; _i < array_length(_w.islands); _i++) {
        var _island = _w.islands[_i];
        if (is_undefined(_island) || !is_array(_island.checklist)) continue;
        for (var _j = 0; _j < array_length(_island.checklist); _j++) {
            var _id = _island.checklist[_j][0];
            if (!is_numeric(_id) || _id <= 0 || _id >= array_length(_w.targets)) continue;
            var _scope = _w.targets[_id];
            if (is_array(_scope) && array_get_index(_scope, _i) >= 0 && !variable_struct_exists(_island.present, string(_id)))
                show_debug_message("PointShop unresolved " + string([_w.tables.ISLAND.rows[_i][1],_w.tables.ITEM.rows[_id][1]]));
        }
    }
    return true;
}

function PointShop_NativeIslandName(_id) {
    return variable_global_get("__DB_ISLAND")[_id][variable_global_get("__STR_E_ISLAND_DATA").name];
}

function PointShop_RefreshNativeLabels(_s) {
    var _locale = variable_global_get("__LANG_ENUM");
    if (variable_struct_get(_s, "stockLanguage") == _locale) return;
    _s.stockLanguage = _locale;
    var _labels = _s.catalog.nativeLabels;
    for (var _i = 0; _i < array_length(_labels); _i++) {
        var _id = _labels[_i], _name = PointShop_NativeIslandName(_id);
        _s.islandLabels[_id][0] = _name;
        _s.islandLabels[_id][1] = _name;
    }
}

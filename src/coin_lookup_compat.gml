function PointShop_RestoreCoinKey(_dictionary, _key) {
    if (ds_map_exists(_dictionary, _key)) return; // Prefer the native registration when present.
    var _rows = variable_global_get("__DB_ITEM");
    for (var _i = 0; _i < array_length(_rows); _i++) {
        var _row = _rows[_i];
        if (!is_array(_row) || _row[1] != _key) continue;
        ds_map_add(_dictionary, _key, _i);
        return;
    }
}

// In 0.4.1.0 a locale reload drops custom item keys, but leaves their rows.
// Add only missing Point Shop keys using the current row positions, never old IDs.
function PointShop_RepairCoinLookups() {
    var _dictionary = variable_global_get("__DICTIONARY_DB_ITEM__");
    if (is_undefined(_dictionary)) return;
    PointShop_RestoreCoinKey(_dictionary, "PointShop@point_coin");
    PointShop_RestoreCoinKey(_dictionary, "PointShop@island_notice_placeholder");
}

OnModUpdate(function() { PointShop_RepairCoinLookups(); });
// A settings click can change language after the update; ground items still draw that frame.
OnModDraw(function() { PointShop_RepairCoinLookups(); });

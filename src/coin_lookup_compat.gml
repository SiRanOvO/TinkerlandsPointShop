// A language reload can drop both custom keys while retaining the item rows.
// Scan the appended items once and leave any surviving registration untouched.
function PointShop_RepairCoinLookups() {
    var _dictionary = variable_global_get("__DICTIONARY_DB_ITEM__");
    if (is_undefined(_dictionary)) return;
    var _coin = "PointShop@point_coin", _notice = "PointShop@island_notice_placeholder";
    var _needCoin = !ds_map_exists(_dictionary, _coin), _needNotice = !ds_map_exists(_dictionary, _notice);
    if (!_needCoin && !_needNotice) return;
    var _rows = variable_global_get("__DB_ITEM");
    for (var _i = array_length(_rows) - 1; _i >= 0; _i--) {
        var _row = _rows[_i];
        if (!is_array(_row)) continue;
        if (_needCoin && _row[1] == _coin) {
            ds_map_add(_dictionary, _coin, _i);
            _needCoin = false;
        } else if (_needNotice && _row[1] == _notice) {
            ds_map_add(_dictionary, _notice, _i);
            _needNotice = false;
        }
        if (!_needCoin && !_needNotice) return;
    }
}

OnModUpdate(function() { PointShop_RepairCoinLookups(); });
// A settings click can change language after the update; ground items still draw that frame.
OnModDraw(function() { PointShop_RepairCoinLookups(); });

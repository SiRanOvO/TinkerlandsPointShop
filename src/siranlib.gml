// Generated from SiRanLib/src/ui.gml. Native actions are selected by the caller.
function PointShop_Chinese() {
    var _language = variable_global_get("__ALL_LANGS__")[variable_global_get("__LANG_ENUM")];
    return (_language == "chinese_simplified" || _language == "chinese_traditional");
}

// Half-open bounds keep adjacent slots from sharing the same click.
function PointShop_ShopHit(_x, _y, _r) {
    return _x >= _r[0] && _x < _r[0] + _r[2] && _y >= _r[1] && _y < _r[1] + _r[3];
}

function PointShop_ClearActions(_keys) {
    for (var _i = 0; _i < array_length(_keys); _i++) {
        if (variable_global_exists(_keys[_i])) variable_global_set(_keys[_i], false);
    }
}

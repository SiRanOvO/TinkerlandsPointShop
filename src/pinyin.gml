// Transliteration is based on the currently displayed name, including mod edits.
function PointShop_Pinyin(_text) {
    var _length = string_length(_text);
    if (string_byte_length(_text) == _length) return "";
    var _data = PointShop_PinyinData();
    if (variable_struct_exists(_data.words, _text)) return variable_struct_get(_data.words, _text);
    var _full = ""; var _initials = ""; var _chinese = false;
    for (var _i = 1; _i <= _length; _i++) {
        var _c = string_char_at(_text, _i);
        var _p = PointShop_PinyinCharacter(_c, _data);
        if (_p != "") {
            _full += _p; _initials += string_char_at(_p, 1); _chinese = true;
        } else if (_c != " " && _c != "-" && _c != "'" && _c != "’") {
            _full += string_lower(_c);
        }
    }
    return _chinese ? _full + " " + _initials : "";
}

function PointShop_PinyinCharacter(_char, _data = PointShop_PinyinData()) {
    var _offset = ord(_char) - 13312;
    if (_offset < 0 || _offset >= 27648) return "";
    var _page = _data.pages[_offset div 256];
    var _at = (_offset mod 256) * 2 + 1;
    var _number = (string_ord_at(_page, _at) - 48) * 32 + string_ord_at(_page, _at + 1) - 48;
    return _number == 0 ? "" : _data.readings[_number - 1];
}

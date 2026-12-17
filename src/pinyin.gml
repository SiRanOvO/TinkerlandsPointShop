// Generated from SiRanLib/src/pinyin.gml.
// Transliteration is based on the currently displayed name, including mod edits.
function PointShop_Pinyin(_text, _data = undefined) {
    var _length = string_length(_text);
    if (string_byte_length(_text) == _length) return "";
    if (is_undefined(_data)) _data = PointShop_PinyinData();
    var _word = variable_struct_get(_data.words, _text);
    if (!is_undefined(_word)) return _word;
    var _full = ""; var _initials = ""; var _chinese = false;
    for (var _i = 1; _i <= _length; _i++) {
        var _cp = string_ord_at(_text, _i);
        var _p = PointShop_PinyinReading(_cp - 13312, _data);
        if (_p != "") {
            _full += _p; _initials += string_char_at(_p, 1); _chinese = true;
        } else {
            var _c = string_char_at(_text, _i);
            if (_c != " " && _c != "-" && _c != "'" && _c != "’") _full += string_lower(_c);
        }
    }
    return _chinese ? _full + " " + _initials : "";
}

function PointShop_PinyinReading(_offset, _data) {
    if (_offset < 0 || _offset >= 27648) return "";
    var _page = _data.pages[_offset div 256];
    var _at = (_offset mod 256) * 2 + 1;
    // Generated pages contain only ASCII digits. A byte lookup needs no UTF-8 seek.
    var _number = (string_byte_at(_page, _at) - 48) * 32 + string_byte_at(_page, _at + 1) - 48;
    return _number == 0 ? "" : _data.readings[_number - 1];
}

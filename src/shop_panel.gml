// Draw borders in output pixels before converting back to the GUI coordinates.
function PointShop_PixelRect(_g, _x, _y, _w, _h) {
    var _left = round((_g.x + _x*_g.z) * _g.px), _top = round((_g.y + _y*_g.z) * _g.py);
    return [_left, _top, round((_g.x + (_x+_w)*_g.z)*_g.px) - _left,
        round((_g.y + (_y+_h)*_g.z)*_g.py) - _top];
}

function PointShop_FramePixels(_g, _left, _top, _right, _bottom, _frame, _fill, _edge) {
    draw_set_color(_frame);
    draw_rectangle(_left/_g.px, _top/_g.py, _right/_g.px, _bottom/_g.py, false);
    draw_set_color(_fill);
    draw_rectangle((_left+_edge)/_g.px, (_top+_edge)/_g.py, (_right-_edge)/_g.px, (_bottom-_edge)/_g.py, false);
}

function PointShop_Inset(_g, _x, _y, _w, _h, _frame, _fill, _edge = 1) {
    var _r = PointShop_PixelRect(_g, _x, _y, _w, _h);
    PointShop_FramePixels(_g, _r[0], _r[1], _r[0]+_r[2], _r[1]+_r[3], _frame, _fill, max(1, round(_edge*_g.scale)));
}

function PointShop_Fill(_g, _x, _y, _w, _h, _colour) {
    var _r = PointShop_PixelRect(_g, _x, _y, _w, _h);
    // At native GUI size the snapped endpoints already align with the inset.
    if (_g.px != 1 || _g.py != 1) {
        if (_w <= 4) _r[2] = max(1, round(_w*_g.z*_g.px));
        if (_h <= 4) _r[3] = max(1, round(_h*_g.z*_g.py));
    }
    draw_set_color(_colour);
    draw_rectangle(_r[0]/_g.px, _r[1]/_g.py, (_r[0]+_r[2])/_g.px, (_r[1]+_r[3])/_g.py, false);
}

function PointShop_DrawBar(_g, _s, _x, _y, _len, _visible, _total, _offset) {
    var _p = _g.pen, _left = round((_g.x+(_x+1)*_g.z)*_g.px - 1.5*_p);
    var _top = round((_g.y+_y*_g.z)*_g.py), _bottom = round((_g.y+(_y+_len)*_g.z)*_g.py);
    var _h = round(max(12, _len*_visible/_total)*_g.z*_g.py);
    var _pos = _top + round((_bottom-_top-_h)*_offset/(_total-_visible));
    draw_set_color(_s.shadow);
    draw_rectangle((_left+_p)/_g.px, _top/_g.py, (_left+2*_p)/_g.px, _bottom/_g.py, false);
    draw_set_color(_s.rule);
    draw_rectangle(_left/_g.px, _pos/_g.py, (_left+3*_p)/_g.px, (_pos+_h)/_g.py, false);
    draw_set_color(_s.muted);
    draw_rectangle((_left+_p)/_g.px, _pos/_g.py, (_left+2*_p)/_g.px, (_pos+_h)/_g.py, false);
}

function PointShop_DrawShell(_g, _ui, _x, _y, _chinese, _empty) {
    var _s = _ui.skin, _r = _g.framePixels;
    draw_sprite_stretched_ext(_s.frame, 0, _r[0]/_g.px, _r[1]/_g.py, _r[2]/_g.px, _r[3]/_g.py, c_white, 1);
    PointShop_Inset(_g, 12, 11, 135, 271, _s.shadow, _s.nav, 2);
    PointShop_Fill(_g, 17, 45, 124, 1, _s.rule);
    PointShop_Fill(_g, 17, 248, 124, 1, _s.rule);
    PointShop_Inset(_g, 151, 12, 424, 31, _s.shadow, _s.rail);
    PointShop_Inset(_g, 151, 250, 424, 30, _s.shadow, _s.rail);
    if (_empty) PointShop_Inset(_g, 151, 51, 424, 194, _s.shadow, _s.rail);
    PointShop_ShopSprite(_g, _s.badge, 31, 27, 22);
    PointShop_Line(_g, 49, 27, PointShop_Text("Point Shop", "积分商店"), _s.gold, _chinese ? 1.76 : 1.45);

    var _editing = instance_exists(_ui.editor), _field = _g.search, _clear = _g.clearSearch;
    var _stroke = _editing ? _s.gold : (PointShop_ShopHit(_x, _y, _field) ? _s.rim : _s.rule);
    PointShop_Inset(_g, _field[0], _field[1], _field[2], _field[3], _stroke, _s.field);
    PointShop_Fill(_g, _field[0]+2, _field[1]+1, _field[2]-4, 2, _s.shadow);
    var _middle = _field[1] + _field[3]/2;
    var _query = PointShop_SearchText(_ui, _editing, _chinese, _field[2]-38, 1.24);
    PointShop_Line(_g, _field[0]+10, _middle, _query, _ui.query == "" && !_editing ? _s.muted : _s.text, 1.24);
    if (_ui.query != "") PointShop_Line(_g, _clear[0]+_clear[2]/2, _middle, "x",
        PointShop_ShopHit(_x, _y, _clear) ? _s.gold : _s.muted, 1.26, 5);

    var _button = _g.buttonPixels;
    draw_sprite_stretched_ext(_s.close, PointShop_ShopHit(_x, _y, _g.close) ? 1 : 0,
        _button[0]/_g.px, _button[1]/_g.py, _button[2]/_g.px, _button[3]/_g.py, c_white, 1);
}

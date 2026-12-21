function PointShop_FinishScan(_w) {
    var _selected = [], _islands = [], _groups = array_length(_w.base);
    for (var _i = 0; _i < _groups; _i++) {
        if (!_w.active[_i]) continue;
        var _spec = _w.base[_i];
        if (array_get_index(_islands, _spec.island) < 0) array_push(_islands, _spec.island);
        array_push(_selected, _spec);
    }
    for (var _id = 0; _id < array_length(_w.islands); _id++) {
        var _island = _w.islands[_id];
        if (is_undefined(_island) || !array_length(_island.additional)) continue;
        if (array_get_index(_islands, _id) < 0) array_push(_islands, _id);
        _selected = array_concat(_selected, _island.additional);
    }
    return {offers:_selected, islands:_islands, groups:_w.groupCount, nativeLabels:_w.nativeLabels};
}

// -1 preps approved quotes. 0..2 mark workstation, cooking and cube outputs.
// 3..6 join sources, habitats and NPCs. 7+ resolves remaining checklist entries.
function PointShop_ScanStep(_w) {
    if (_w.stage == -1) { PointShop_PrepareOffers(_w); return false; }
    if (_w.stage < 3) {
        var _cube = _w.stage == 2;
        var _db = _w.stage == 0 ? _w.tables.RECIPE : _w.tables.COOK;
        var _rows = _cube ? variable_global_get("__CUBE_RECIPES") : _db.rows;
        var _end = min(_w.cursor + 64, array_length(_rows));
        for (var _i = _w.cursor; _i < _end; _i++) {
            var _r = _rows[_i];
            if (!is_array(_r)) continue;
            if (_cube) {
                if (array_length(_r) == 4 && is_array(_r[3])) PointShop_MarkCraft(_w, _r[3][0]);
            } else {
                var _product = _r[_db.fields.product];
                PointShop_MarkCraft(_w, _product);
                if (_w.stage == 0 && is_numeric(_product) && _r[_db.fields.unlockable] == false
                    && is_array(_r[_db.fields.recipe])) _w.lockedRecipe[_product] = true;
            }
        }
        _w.cursor = _end;
        if (_end == array_length(_rows)) { _w.stage++; _w.cursor = 0; }
        return false;
    }
    if (_w.stage == 3) {
        PointShop_ApplySource(_w, _w.rules[_w.cursor]);
        if (++_w.cursor == array_length(_w.rules)) { _w.stage++; _w.cursor = 0; }
        return false;
    }
    if (_w.stage == 4) {
        PointShop_LoadSite(_w, _w.sites[_w.cursor]);
        if (++_w.cursor == array_length(_w.sites)) { _w.stage++; _w.cursor = 0; }
        return false;
    }
    if (_w.stage == 5) {
        PointShop_CommunityRewards(_w, _w.tables.NPC.rows[_w.cursor]);
        if (++_w.cursor == array_length(_w.tables.NPC.rows)) { _w.stage++; _w.cursor = 0; }
        return false;
    }
    if (_w.stage == 6) {
        if (_w.cursor < array_length(_w.extra)) {
            PointShop_ApplySource(_w, _w.extra[_w.cursor++]);
            return false;
        }
        PointShop_Unmatched(_w);
        _w.stage++; _w.cursor = 0;
        return !_w.missing;
    }
    return PointShop_MatchChecklist(_w);
}

// The cube is empty during OnModLoad. Start after its first initialization,
// and finish before showing a storefront if a save was loaded immediately.
function PointShop_UpdateStock(_s, _inWorld) {
    if (is_undefined(_s.scan) && (!variable_global_exists("__CUBE_RECIPES")
        || !array_length(variable_global_get("__CUBE_RECIPES")))) return;
    var _start = get_timer();
    if (is_undefined(_s.scan)) _s.scan = PointShop_StartScan(_s);
    var _w = _s.scan;
    do {
        if (PointShop_ScanStep(_w)) {
            _s.catalog = PointShop_FinishScan(_w);
            _s.scan = undefined;
            break;
        }
    } until (get_timer() - _start >= (_inWorld ? 4000 : 2800));
    var _elapsed = get_timer() - _start;
    _w.duration += _elapsed; _w.peak = max(_w.peak, _elapsed); _w.steps++;
    if (is_undefined(_s.scan)) {
        show_debug_message("PointShop catalog " + json_stringify({offers:array_length(_s.catalog.offers),
            islands:array_length(_s.catalog.islands),steps:_w.steps,us:_w.duration,peak:_w.peak,unresolved:_w.missing}));
    }
}

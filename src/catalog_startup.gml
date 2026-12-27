function PointShop_FinishScan(_w) {
    // Compact approved rows in place, retaining their order even when a source vanished.
    var _selected = _w.base, _count = array_length(_selected), _keep = 0, _islands = [];
    for (var _i = 0; _i < _count; _i++) {
        var _spec = _selected[_i];
        // Only successful live source matches assign a slot.
        if (!variable_struct_exists(_spec, "slot")) continue;
        _spec.island = _w.actual[_spec.island];
        // The builder orders approved quotes by island.
        if (_keep == 0 || _selected[_keep - 1].island != _spec.island) array_push(_islands, _spec.island);
        if (_keep != _i) _selected[_keep] = _spec;
        _keep++;
    }
    if (_keep < _count) array_delete(_selected, _keep, _count - _keep);
    for (var _id = 0; _id < array_length(_w.islands); _id++) {
        var _island = _w.islands[_id];
        if (is_undefined(_island) || !array_length(_island.additional)) continue;
        if (array_get_index(_islands, _id) < 0) array_push(_islands, _id);
        array_copy(_selected, array_length(_selected), _island.additional, 0, array_length(_island.additional));
    }
    return {offers:_selected, islands:_islands, groups:_w.groupCount, nativeLabels:_w.nativeLabels};
}

// Process each source after its prerequisites. Yield after one native source
// or a batch of recipe rows, leaving the frame budget to UpdateStock.
function PointShop_ScanStep(_w) {
    var _rows, _next;
    switch (_w.stage) {
        case "RECIPE":
        case "COOK":
        case "CUBE":
            PointShop_ScanCrafts(_w);
            return false;
        case "stock":
            _w.base = PointShop_CatalogStock();
            _w.stage = "approved";
            return false;
        case "approved":  _rows = _w.rules; _next = "habitats"; break;
        case "habitats":  _rows = _w.sites; _next = "residents"; break;
        case "residents": _rows = _w.tables.NPC.rows; _next = "extra"; break;
        case "extra":     _rows = _w.extra; _next = "checklist"; break;
        case "checklist": return PointShop_MatchChecklist(_w);
    }
    if (_w.cursor < array_length(_rows)) {
        var _row = _rows[_w.cursor++];
        if (_w.stage == "habitats") PointShop_LoadSite(_w, _row);
        else if (_w.stage == "residents") PointShop_CommunityRewards(_w, _row);
        else PointShop_ApplySource(_w, _row);
        return false;
    }
    _w.stage = _next;
    _w.cursor = 0;
    if (_next != "checklist") return false;
    PointShop_Unmatched(_w);
    return !_w.missing;
}

// These tables contain over a thousand mostly numeric outputs. Resolve
// string keys only for mods that supply them, using the current dictionary.
function PointShop_ScanCrafts(_w) {
    var _cube = _w.stage == "CUBE", _workstation = _w.stage == "RECIPE";
    var _db = _cube ? undefined : variable_struct_get(_w.tables, _w.stage);
    var _rows = _cube ? variable_global_get("__CUBE_RECIPES") : _db.rows;
    var _fields = _cube ? undefined : _db.fields;
    var _craft = _w.craft, _limit = array_length(_craft);
    var _end = min(_w.cursor + 64, array_length(_rows));
    for (var _i = _w.cursor; _i < _end; _i++) {
        var _r = _rows[_i];
        if (!is_array(_r)) continue;
        if (_cube && (array_length(_r) != 4 || !is_array(_r[3]))) continue;
        var _product = _cube ? _r[3][0] : _r[_fields.product];
        if (is_string(_product)) {
            var _id = ds_map_find_value(variable_global_get("__DICTIONARY_DB_ITEM__"), _product);
            var _item = PointShop_NativeRow(_w.tables.ITEM.rows, _id);
            if (!is_undefined(_item) && _item[1] == _product) _craft[_id] = true;
            continue;
        }
        if (!is_numeric(_product) || _product <= 0 || _product >= _limit) continue;
        _craft[_product] = true;
        if (_workstation && _r[_fields.unlockable] == false && is_array(_r[_fields.recipe]))
            _w.lockedRecipe[_product] = true;
    }
    _w.cursor = _end;
    if (_end < array_length(_rows)) return;
    _w.stage = _cube ? "stock" : _workstation ? "COOK" : "CUBE";
    _w.cursor = 0;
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

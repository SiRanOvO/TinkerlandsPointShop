// Existing bank and habitat observations establish location. Resolve their
// current daytime/nighttime monster pools and fishing treasures at launch.
function PointShop_QueueOrigin(_w, _table, _row, _area, _kind) {
    var _key = _row[1], _tag = _table + ":" + _key;
    if (variable_struct_exists(_w.references, _tag)) return;
    var _island = _w.actual[_area[0]];
    if (is_undefined(_island)) return;
    var _route = _tag + ":" + string(_island);
    if (variable_struct_exists(_w.queue, _route)) return;
    variable_struct_set(_w.queue, _route, true);
    var _omit = variable_struct_get(_w.omit, _tag) ?? [];
    var _parent = {island:_island, region:_area[1], lockLabel:["",""], gate:undefined};
    array_push(_w.extra, [_table, _key, _kind, [], _omit, _row[0], _parent]);
}

function PointShop_LoadHabitat(_w, _links, _locations) {
    if (!is_array(_links) || !array_length(_locations)) return;
    var _f = _w.tables.MOB.fields;
    for (var _p = 0; _p < array_length(_links); _p++) {
        var _link = _links[_p];
        if (_link[1] <= 0 || !is_numeric(_link[0])) continue;
        var _pool = PointShop_NativeRow(_w.tables.MOB_POOL.rows, _link[0]);
        if (is_undefined(_pool)) continue;
        var _mobs = _pool[_w.tables.MOB_POOL.fields.mobs];
        if (!is_array(_mobs)) continue;
        for (var _m = 0; _m < array_length(_mobs); _m++) {
            if (_mobs[_m][1] <= 0) continue;
            var _row = PointShop_NativeRow(_w.tables.MOB.rows, _mobs[_m][0]);
            if (is_undefined(_row) || _row[_f.boss] || _row[_f.miniboss] || _row[_f.is_critter]
                || !_row[_f.can_be_damaged] || !is_array(_row[_f.loot])) continue;
            var _condition = _row[_f.cs_onmobspawncondition];
            if (!is_undefined(_condition) && _condition != "undefined") continue;
            var _kind = string_pos("mimic_", _row[1]) == 1 ? "chest" : "land_drop";
            for (var _i = 0; _i < array_length(_locations); _i++)
                PointShop_QueueOrigin(_w, "MOB", _row, _locations[_i], _kind);
        }
    }
}

function PointShop_LoadSite(_w, _scope) {
    var _row = PointShop_SourceRow(_w, "BIOME", _scope[0], _scope[1]);
    if (is_undefined(_row)) return;
    var _f = _w.tables.BIOME.fields;
    PointShop_LoadHabitat(_w, _row[_f.mob_pool_day], _scope[2]);
    PointShop_LoadHabitat(_w, _row[_f.mob_pool_night], _scope[2]);
    var _list = _row[_f.fish_chests], _locations = _scope[3];
    if (!is_array(_list) || !array_length(_locations)) return;
    for (var _i = 0; _i < array_length(_list); _i++) {
        if (_list[_i][1] <= 0) continue;
        var _fish = PointShop_NativeRow(_w.tables.FISH.rows, _list[_i][0]);
        if (is_undefined(_fish)) continue;
        for (var _j = 0; _j < array_length(_locations); _j++)
            PointShop_QueueOrigin(_w, "FISH", _fish, _locations[_j], "fishing_treasure");
    }
}

function PointShop_CommunityRewards(_w, _npc) {
    if (!is_array(_npc) || !is_numeric(_npc[0])) return;
    var _fields = _w.tables.NPC.fields;
    if (!_npc[_fields.can_join_community]) return;
    if (is_array(_npc[_fields.shop])) PointShop_QueueOrigin(_w, "NPC", _npc, [0,0], "npc");
    var _quests = _npc[_fields.quests];
    if (!is_array(_quests)) return;
    for (var _j = 0; _j < array_length(_quests); _j++) {
        var _r = PointShop_NativeRow(_w.tables.QUEST.rows, _quests[_j][0]);
        if (!is_undefined(_r)) PointShop_QueueOrigin(_w, "QUEST", _r, [0,0], "npc");
    }
}

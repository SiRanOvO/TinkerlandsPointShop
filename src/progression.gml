// A legacy claim needs both the pre-enrollment stock world completion flag
// and evidence in this character's own codex. Neither alone proves a claim.
function PointShop_LegacyBosses() {
    return [
        ["defeatedMineralSpider", ["mineral_spider"]],
        ["defeatedQuetzalcoatl", ["boss_quetzalcoatl"]],
        ["defeatedBabaYaga", ["boss_babayaga"]],
        ["defeatedBanshee", ["boss_banshee"]],
        ["defeatedTutAndCmon", ["boss_tut", "boss_cmon"]],
        ["defeatedDeepSeaKing", ["boss_deep_sea_king"]],
        ["defeatedMagmaWorm", ["boss_magma_worm"]],
        ["defeatedMagmaConstruct", ["boss_magma_construct"]],
        ["defeatedPirateLeader", ["boss_pirate_leader"]],
        ["defeatedPhoenixDay", ["boss_day_phoenix"]],
        ["defeatedPhoenixNight", ["boss_night_phoenix"]],
        ["defeatedPhoenixEclipse", ["boss_day_eclipse", "boss_night_eclipse"]]
    ];
}

function PointShop_StageFlag(_flag) {
    return variable_struct_get(variable_global_get("__WORLD_FLAGS").progression, _flag) == true;
}

function PointShop_LegacyBaseline() {
    var _world = variable_global_get("__WORLD_FLAGS"), _key = "PointShop@legacy_flags_v1";
    var _baseline = variable_struct_get(_world, _key);
    if (!is_undefined(_baseline)) return _baseline;
    _baseline = {};
    var _rows = PointShop_LegacyBosses();
    for (var _i = 0; _i < array_length(_rows); _i++) {
        var _flag = _rows[_i][0];
        if (PointShop_StageFlag(_flag)) variable_struct_set(_baseline, _flag, true);
    }
    variable_struct_set(_world, _key, _baseline);
    return _baseline;
}

function PointShop_CodexCleared(_mobID) {
    var _codex = variable_global_get("__PLAYER_INFO").codex;
    if (!is_struct(_codex) || !is_struct(_codex.mobDefeated)) return false;
    var _record = variable_struct_get(_codex.mobDefeated, string(_mobID));
    return is_struct(_record) && _record.defeated > 0;
}

function PointShop_CodexClearedKey(_mobs, _key) {
    for (var _i = 1; _i < array_length(_mobs); _i++) {
        var _row = _mobs[_i];
        if (is_array(_row) && _row[1] == _key) return PointShop_CodexCleared(_row[0]);
    }
    return false;
}

function PointShop_EnrollProgression(_account = PointShop_Account(true)) {
    if (variable_struct_exists(_account, "bossClears")) return _account.bossClears;
    var _clears = {}, _baseline = PointShop_LegacyBaseline();
    var _mobs = variable_global_get("__DB_MOB"), _rows = PointShop_LegacyBosses();
    for (var _i = 0; _i < array_length(_rows); _i++) {
        var _row = _rows[_i], _keys = _row[1];
        if (!variable_struct_exists(_baseline, _row[0])) continue;
        for (var _j = 0; _j < array_length(_keys); _j++) {
            var _key = _keys[_j];
            if (PointShop_CodexClearedKey(_mobs, _key)) variable_struct_set(_clears, _key, true);
        }
    }
    _account.bossClears = _clears;
    return _clears;
}

function PointShop_BossCleared(_key, _account = undefined) {
    _account = _account ?? PointShop_Account(false);
    if (is_undefined(_account) || !variable_struct_exists(_account, "bossClears")) return false;
    return variable_struct_get(_account.bossClears, _key) == true;
}

function PointShop_GateMet(_gate, _account = undefined) {
    if (is_undefined(_gate)) return true;
    for (var _i = 0; _i < array_length(_gate.bosses); _i++) {
        if (!PointShop_BossCleared(_gate.bosses[_i], _account)) return false;
    }
    return true;
}

OnMobDeath(function(_mob) {
    var _s = variable_global_get("__PointShopCoins");
    if (_s.online() || !instance_exists(MY_PLAYER) || !_mob.isBoss) return;
    var _row = variable_global_get("__DB_MOB")[_mob.mobID];
    var _key = _row[1];
    if (string_pos("minion_", _key) == 1) return;
    // The native codex is updated before this event. The event supplies the
    // current world; the character-wide codex alone cannot supply it.
    if (!PointShop_CodexCleared(_mob.mobID)) return;
    variable_struct_set(PointShop_EnrollProgression(), _key, true);
});

function PointShop_EconomyOption(_id, _name, _help, _min, _max, _read, _write) {
    return {id: _id, name: [_name[0], _name[1], _name[1]], description: [_help[0], _help[1], _help[1]],
        kind: "integer", minimum: _min, maximum: _max, read: _read, write: _write};
}

function PointShop_WriteEconomyOption(_id, _section, _key, _value) {
    var _s = variable_global_get("__PointShopCoins");
    ini_open("point_shop.ini");
    ini_write_real(_section, _key, _value);
    ini_close();
    if (_id == "transferLot") {
        _s.transferLot = [_s.transferLot[0], _value];
        // OrderBranchRows puts the unique coin lot last. Previews have no lot.
        var _branches = PointShop_ShopState().branches;
        for (var _i = 0; _i < array_length(_branches); _i++) {
            var _rows = _branches[_i].rows;
            if (array_length(_rows) == 0) continue;
            var _last = _rows[array_length(_rows) - 1];
            if (_last.item == "PointShop@point_coin") _last.price = _value;
        }
    } else {
        if (_id == "priceScale" && _s.priceScale != _value)
            PointShop_RescaleOffers(PointShop_ShopState().branches, _s.priceScale, _value);
        variable_struct_set(_s, _id, _value);
    }
}

// catalog_prices.offer_price always starts with integer base prices.
// The filtered shelf shares the original offers, including their alternate routes.
function PointShop_RescaleOffers(_branches, _old, _new) {
    for (var _i = 0; _i < array_length(_branches); _i++) {
        var _rows = _branches[_i].rows;
        for (var _j = 0; _j < array_length(_rows); _j++) {
            var _row = _rows[_j];
            if (_row.item == "PointShop@point_coin") continue;
            _row.price = (_row.price / _old) * _new;
            var _paths = variable_struct_get(_row, "alternates");
            if (is_undefined(_paths)) continue;
            for (var _k = 0; _k < array_length(_paths); _k++) {
                var _path = _paths[_k];
                _path.price = (_path.price / _old) * _new;
            }
        }
    }
}

function PointShop_ReadScale() { return variable_global_get("__PointShopCoins").priceScale; }
function PointShop_ReadNormal() { return variable_global_get("__PointShopCoins").normal; }
function PointShop_ReadElite() { return variable_global_get("__PointShopCoins").elite; }
function PointShop_ReadBoss() { return variable_global_get("__PointShopCoins").boss; }
function PointShop_ReadTransfer() { return PointShop_TransferLot()[1]; }

function PointShop_WriteScale(_v) { PointShop_WriteEconomyOption("priceScale", "Prices", "Multiplier", clamp(floor(_v), 1, 100)); }
function PointShop_WriteNormal(_v) { PointShop_WriteEconomyOption("normal", "Rewards", "Normal", clamp(floor(_v), 1, 999)); }
function PointShop_WriteElite(_v) { PointShop_WriteEconomyOption("elite", "Rewards", "Elite", clamp(floor(_v), 1, 999)); }
function PointShop_WriteBoss(_v) { PointShop_WriteEconomyOption("boss", "Rewards", "Boss", clamp(floor(_v), 1, 999)); }
function PointShop_WriteTransfer(_v) { PointShop_WriteEconomyOption("transferLot", "Transfer", "Price", max(floor(_v), 11)); }

function PointShop_ScaledPrice(_price, _scale = PointShop_ReadScale()) {
    return round(_price * _scale / @DEFAULT_PRICE_SCALE@);
}

OnModUpdate(function() {
    var _s = variable_global_get("__PointShopCoins");
    if (_s.settingsAttempted || !variable_global_exists("__SIRAN_MOD_SETTINGS")) return;
    var _api = variable_global_get("__SIRAN_MOD_SETTINGS");
    if (_api.version != 1 || variable_struct_get(_api, "integerOptions") != true) return;
    _s.settingsAttempted = true;
    var _name = ["Point Shop", "积分商店", "积分商店"];
    var _price = PointShop_EconomyOption("priceScale", ["Product price multiplier", "商品价格倍率"],
        ["Multiplies base product prices in all shops (default: 10). Does not change balances or coin bundle prices.",
         "默认 10 倍，乘各店商品基准价；余额与积分币组价不变。"], 1, 100, PointShop_ReadScale, PointShop_WriteScale);
    var _normal = PointShop_EconomyOption("normal", ["Normal enemy points", "普通怪掉落积分"],
        ["Default: 1 point. Applies to newly spawned normal enemies that can drop loot.",
         "默认 1 分。只影响之后生成、且符合原版掉落规则的普通怪。"], 1, 999, PointShop_ReadNormal, PointShop_WriteNormal);
    var _elite = PointShop_EconomyOption("elite", ["Elite enemy points", "精英掉落积分"],
        ["Default: 3 points. Applies to newly spawned elites; any existing drops keep their value.",
         "默认 3 分。对之后生成的精英生效，已掉落的积分币不变。"], 1, 999, PointShop_ReadElite, PointShop_WriteElite);
    var _boss = PointShop_EconomyOption("boss", ["Boss points", "首领掉落积分"],
        ["Default: 5 points. Applies to newly spawned bosses and does not change first-clear unlocks.",
         "默认 5 分。对之后生成的首领生效，不改变商品的首胜门槛。"], 1, 999, PointShop_ReadBoss, PointShop_WriteBoss);
    var _transfer = PointShop_EconomyOption("transferLot", ["Coin bundle cost (10 coins)", "积分币组价（10 枚）"],
        ["Default: 50 points per bundle, minimum 11. Each coin credits 1 point when picked up.",
         "默认 50 分，最低 11 分；拾取每枚入账 1 分。"], 11, max(999999999, _s.transferLot[1]), PointShop_ReadTransfer, PointShop_WriteTransfer);
    var _provider = {id: "siran.point_shop", name: _name, shortName: _name, options: [_price, _normal, _elite, _boss, _transfer]};
    var _registered = _api.register(_provider);
    if (!_registered) show_debug_message("Point Shop: QoL settings registration rejected");
});

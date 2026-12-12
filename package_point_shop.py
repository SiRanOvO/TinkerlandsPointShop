"""Write the Point Shop game ZIP from authored scripts and an explicit catalog."""
import json
import re
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

LANGUAGES = (
    "english", "spanish", "french", "german", "portuguese", "japanese",
    "korean", "chinese_traditional", "chinese_simplified", "russian",
)
RUNTIME_PARTS = (
    "wallet.gml", "coin_lookup_compat.gml", "coins.gml", "settings.gml", "coin_art.gml", "progression.gml",
    "exchange.gml", "catalog.gml", "pinyin_data.gml", "pinyin.gml", "shop_ui.gml",
    "shop_draw.gml", "inventory_panel.gml",
)


def write_package(root, target, version, catalog, price_scale):
    if not re.fullmatch(r"\d+\.\d+\.\d+", version):
        raise ValueError(f"Expected a three-part version, got {version}")
    coin = {
        "id": 64031, "key": "PointShop@point_coin", "name": "Points", "type": "Etc",
        "width": 1, "height": 1, "icon": "sprItemCoinCopper", "ingame_sprite": "sprItemCoinCopper", "quantity_max": 999,
        "show": 1, "buy": 0, "sell": 0,
    }
    # Used by native pickup notifications only; never offered as a physical item.
    notice = {**coin, "id": 64033, "key": "PointShop@island_notice_placeholder", "show": 0}
    parts = {name: (root / "src" / name).read_text(encoding="utf-8") for name in RUNTIME_PARTS}
    # The pickup label table includes islands with no shop. Stock already includes every branch and gate.
    stock = catalog[catalog.index("function PointShop_CatalogStock()"):]
    labels = parts["shop_ui.gml"] + parts["shop_draw.gml"] + stock
    # Full-width brackets are used only for literal search input.
    glyphs = "".join(sorted(c for c in set(labels) if ord(c) >= 128 and c not in "［］"))
    code = "\n".join(parts.values()).replace("@SHOP_GLYPHS@", glyphs)
    code = code.replace("@DEFAULT_PRICE_SCALE@", str(price_scale)) + "\n" + catalog
    script = {"key": "PointShop@coins", "id": 64032, "event": "E_CS_EVENT.None",
              "code": code.replace(",", "#$#").replace('"', "%$%")}
    entries = {language: "{}" for language in LANGUAGES}
    entries.update({
        "items/PointShop@point_coin.json": json.dumps(coin),
        "items/PointShop@island_notice_placeholder.json": json.dumps(notice),
        "scripts/PointShop@coins.json": json.dumps(script),
        "LICENSE-pypinyin.txt": (root / "third_party/LICENSE-pypinyin.txt").read_bytes(),
    })

    target.parent.mkdir(parents=True, exist_ok=True)
    with ZipFile(target, "w", ZIP_DEFLATED) as package:
        package.comment = f"Point Shop for Tinkerlands {version}".encode()
        for name, payload in entries.items():
            # Fixed entry metadata makes builds independent of file mtimes.
            package.writestr(ZipInfo(name), payload, compress_type=ZIP_DEFLATED)
    with ZipFile(target) as package:
        if not all(isinstance(json.loads(package.read(lang)), dict) for lang in LANGUAGES):
            raise ValueError("Every game language must have a JSON object")
    return target

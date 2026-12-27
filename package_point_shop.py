"""Write the Point Shop game ZIP from authored scripts and an explicit catalog."""
import json
from siranlib import LANGUAGES, check_version, script_record, verify_package
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

RUNTIME_PARTS = (
    "siranlib.gml", "wallet.gml", "coin_lookup_compat.gml", "coins.gml", "settings.gml", "coin_art.gml",
    "progression.gml", "exchange.gml", "native_sources.gml", "catalog_scan.gml", "catalog_discovery.gml",
    "catalog_habitats.gml", "catalog_startup.gml", "catalog.gml", "pinyin_data.gml", "pinyin.gml",
    "shop_ui.gml", "shop_skin.gml", "shop_panel.gml", "shop_search.gml", "shop_draw.gml", "inventory_panel.gml",
)


def catalog_list(catalog, name):
    """Read a generated table, including sparse island numbers and verbatim JSON chunks."""
    block = catalog.split(f"function PointShop_{name}() {{ return ", 1)[1].split("; }", 1)[0]
    if block.startswith("json_parse(@'"):
        data = block.removeprefix("json_parse(@'").removesuffix("')")
        return json.loads(data.replace("' +\n    @'", ""))
    return json.loads(block.replace("undefined", "null"))


def write_package(root, target, version, catalog, price_scale):
    check_version(version)
    coin = {
        "id": 64031, "key": "PointShop@point_coin", "name": "Points", "type": "Etc",
        "width": 1, "height": 1, "icon": "sprItemCoinCopper", "ingame_sprite": "sprItemCoinCopper", "quantity_max": 999,
        "show": 1, "buy": 0, "sell": 0,
    }
    # Used by native pickup notifications only; never offered as a physical item.
    notice = {**coin, "id": 64033, "key": "PointShop@island_notice_placeholder", "show": 0}
    parts = {name: (root / "src" / name).read_text(encoding="utf-8") for name in RUNTIME_PARTS}
    # Only active stores need their labels in the shop's initial glyph set.
    names = catalog_list(catalog, "CatalogIslandLabels")
    branches = "".join(names[i][1] for i in catalog_list(catalog, "CatalogIslands"))
    locks = "".join(gate["lockLabel"][1] for gate in catalog_list(catalog, "CatalogGates"))
    labels = "".join(script for name, script in parts.items() if name.startswith("shop_")) + branches + locks
    # Full-width brackets are used only for literal search input.
    glyphs = "".join(sorted(c for c in set(labels) if ord(c) >= 128 and c not in "［］"))
    # Keep source line numbers for diagnostics. Comments stay in the source distribution.
    code = "\n".join(parts.values()).replace("@SHOP_GLYPHS@", glyphs)
    code = "\n".join("" if line.lstrip().startswith("//") else line for line in code.split("\n"))
    code = code.replace("@DEFAULT_PRICE_SCALE@", str(price_scale)) + "\n" + catalog
    script = script_record("PointShop@coins", 64032, code)
    entries = {language: "{}" for language in LANGUAGES}
    entries.update({
        "items/PointShop@point_coin.json": json.dumps(coin),
        "items/PointShop@island_notice_placeholder.json": json.dumps(notice),
        "scripts/PointShop@coins.json": json.dumps(script, ensure_ascii=False),
        "LICENSE-pypinyin.txt": (root / "third_party/LICENSE-pypinyin.txt").read_bytes(),
    })

    target.parent.mkdir(parents=True, exist_ok=True)
    with ZipFile(target, "w", ZIP_DEFLATED) as package:
        package.comment = f"Point Shop for Tinkerlands {version}".encode()
        for name, payload in entries.items():
            # Fixed entry metadata makes builds independent of file mtimes.
            package.writestr(ZipInfo(name), payload, compress_type=ZIP_DEFLATED, compresslevel=8)
    with ZipFile(target) as package:
        verify_package(package, {"scripts/PointShop@coins.json": code})
    return target

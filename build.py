"""Build the Point Shop installation ZIP without a game or third-party dependencies."""
from pathlib import Path
from package_point_shop import write_package

VERSION = '1.0.0'
PRICE_SCALE = 10
ROOT = Path(__file__).resolve().parent

if __name__ == "__main__":
    parts = sorted((ROOT / "catalog").glob("stock-*.gmlpart"))
    if not parts:
        raise FileNotFoundError("Catalog snapshot is missing")
    catalog = "".join(part.read_text(encoding="utf-8") for part in parts)
    print(write_package(ROOT, ROOT / f"Point_Shop_{VERSION}.zip", VERSION, catalog, PRICE_SCALE))

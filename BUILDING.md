# Building Point Shop

Run `python -B build.py` with Python 3.10 or later. The builder writes the installation ZIP at the repository root and needs neither a game installation nor any external packages.

`src/` contains the authored runtime scripts. `catalog/stock-*.gmlpart` contains the authored offer declarations and wallet routing, concatenated in filename order. There is one line per source offer; multiple sources can contribute to the same in-game product card. The fragments are a release snapshot, so the builder does not depend on original game tables, private logs or save files.

Point Shop refers to the game's item icons, fonts and other UI resources by their in-game identifiers. The repository and mod ZIP do not redistribute game files. Pinyin data is covered by the bundled [pypinyin license](third_party/LICENSE-pypinyin.txt).

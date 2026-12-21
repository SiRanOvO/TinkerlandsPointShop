# Building Point Shop

Run `python -B build.py` with Python 3.10 or later. The builder writes the installation ZIP at the repository root and needs neither a game installation nor any external packages.

`src/` contains the authored runtime scripts. `catalog/stock-*.gmlpart` contains the authored offer declarations and wallet routing, concatenated in filename order. Each line holds one source offer. Multiple sources can contribute to the same in-game product card. The development build checks the installed Steam public build and refreshes its native game data when the build changes. This repository ships the resulting offer declarations so you can reproduce the released ZIP offline. Installing a game update does not rewrite the ZIP.

Point Shop refers to the game's item icons, fonts and other UI resources by their in-game identifiers. The repository and mod ZIP do not redistribute game files. Pinyin data is covered by the bundled [pypinyin license](third_party/LICENSE-pypinyin.txt).

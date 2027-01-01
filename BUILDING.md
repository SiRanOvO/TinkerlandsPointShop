# Building Point Shop

Run `python3 -B build.py` with Python 3.10 or later. The builder writes the installation ZIP at the repository root and needs neither a game installation nor any external packages.

`src/` contains the runtime scripts. The builder concatenates the source rules, reference prices, island routing and edition-specific declarations in `catalog/stock-*.gmlpart` in filename order. These files are sufficient to reproduce the released ZIP offline.

At launch the mod waits for the native recipes, matches stable source and item keys against the running game's tables and resolves positive drops, including nested pools. It recalculates eligible offers, merges alternative prices and keeps the result in memory. Player-specific balances, visits and boss defeats remain separate. The scan does not download data or rewrite the ZIP. New acquisition systems that do not expose a source in the known tables may require new rules.

Point Shop refers to the game's item icons, fonts and other UI resources by their in-game identifiers. The repository and mod ZIP do not redistribute game files. Pinyin data is covered by the bundled [pypinyin license](third_party/LICENSE-pypinyin.txt).

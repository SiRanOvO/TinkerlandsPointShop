# Point Shop for Tinkerlands

[简体中文](README.md) · **English** · [Download the latest release](https://github.com/SiRanOvO/TinkerlandsPointShop/releases/latest) · [Release notes](https://github.com/SiRanOvO/TinkerlandsPointShop/releases)

Point Shop gives you a predictable alternative to farming selected random drops. Pick up Point Coins from defeated enemies and spend the island's points on weapons, accessories, instruments, hooks, blueprints, permanent upgrades, mounts, pets, and selected boss loot. It supports **single-player on Steam Tinkerlands 0.4.2.1**.

## Install

1. Download `Point_Shop_1.5.0.zip` under **Assets** on the [latest release](https://github.com/SiRanOvO/TinkerlandsPointShop/releases/latest).
2. Exit the game. Use Steam's **Browse local files** to find the Tinkerlands installation folder. Put the ZIP in its `mods` folder **without extracting it**. Create the folder if needed. When upgrading, move the old Point Shop ZIP out of that folder so only one version loads. Your characters, worlds, and point balances carry over.
3. Start the game and enter a single-player world. Left-click a balance in the on-screen HUD to open that shop. No other mod is required.

**After a game update**  On startup, the shop reads local island checklists, loot, chests, fishing and recipe data. Eligible items with identifiable sources appear in the corresponding shops. New islands with eligible stock get their own branch. No manual refresh, internet connection or other mod is required. Special scripted rewards may still need a Point Shop update.

**Changing languages**  Point Coins still drop, can be bought, and can be picked up after an in-game language change without restarting. This applies only to Point Shop items.

## Play

- **Earn points**  Eligible enemies drop physical Point Coins. Picking them up credits the local island type. Islands of the same type share a wallet within one character and world, including their surface and underground areas. Base rewards for normal, elite, and boss enemies are 1, 3, and 5 points. Vanilla double-loot effects can increase the drops.
- **Xmas Island** has its own balance. Ice Skates, Xmas Stocking, Xmas Tree Star, Naughty List and Reindeer Antlers are available on arrival. Defeat the Giftmaster’s final phase to unlock four weapons, the bells, a mount, a pet and the boss soul.
- **Mounts and pets** are available across the islands. Find the Winter Wolf and Frog Prince mounts on Main Island and the Seahorse in Coraline Fields. Defeat both Eclipse Phoenixes to unlock both Phoenix mounts and the Sunset Worm on either Day or Night Island. Island completion rewards remain exclusive to the base game.
- **Find an offer**  Pick a branch on the left. Teal marks the current branch. Search starts in that shop. Chinese locales also accept full pinyin and initials such as `shengminghua` and `smh`. Enter confirms the search. Hover over an item to see its name and check the footer for the branch balance, price and any requirements.
- **Search other shops**  When there are no local matches, select **Search other shops** to compare prices and availability. Scroll to see more results. Select a row to open that branch with your search intact. A gold border marks the item. Click the item slot to redeem it. The small x in the search field clears your search. The gold X in the upper right closes the shop.
- **Redeem**  Left-click an item slot for one offer. You can purchase remotely after visiting the branch's island type, but not spend another branch's balance. Some offers require your character to defeat the listed bosses in the current world. You can redeem items on any difficulty without keys, puzzles or an active Truth effect. Items that do not fit in your inventory drop at your feet.
- **Transfer points**  By default, 50 points buy 10 Point Coins. Drop and pick them up on the destination island for 1 point per coin there.
- **Move the HUD**  Right-drag to reposition it. The HUD shows only the local branch, or Main Island if there is no local shop. Switch branches inside the shop to see other balances. Point deposits still follow the usual island rules. The shop and the native backpack open and close independently.

## Optional settings

With a version of SiRan's QoL that supports numeric settings, use **Mod Settings → Point Shop** to adjust product prices, the three reward tiers, and the coin bundle price. Without QoL, copy the [example INI](point_shop.example.ini) to `%LOCALAPPDATA%\Tinkerlands\point_shop.ini`, edit it, and restart. A bundle always contains 10 coins and costs at least 11 points.

The branch layout was inspired by [Terraria Point Shop](https://github.com/487666123/PointShop). Pinyin data from [pypinyin](https://github.com/mozillazg/python-pinyin) is bundled under its [MIT license](third_party/LICENSE-pypinyin.txt).

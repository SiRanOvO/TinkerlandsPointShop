# Point Shop for Tinkerlands

**简体中文** · [English](README.en.md) · [下载最新版本](https://github.com/SiRanOvO/TinkerlandsPointShop/releases/latest)

积分商店把一部分随机掉落变成可预期的兑换。击败怪物并拾取积分币，即可用对应岛屿的积分兑换已核实的武器、配饰、乐器、抓钩、蓝图、永久属性道具和部分 Boss 掉落。适用于 **Steam 正式版 0.4.1.0 的单人游戏**。

## 安装

1. 本版安装包为 `Point_Shop_1.1.0.zip`。公开版本可从 [最新 Release](https://github.com/SiRanOvO/TinkerlandsPointShop/releases/latest) 的 **Assets** 下载。不要下载 GitHub 自动生成的 **Source code** 压缩包。
2. 退出游戏。在 Steam 中管理 Tinkerlands，选择「浏览本地文件」，把 ZIP 原样放入游戏安装目录的 `mods` 文件夹，**不要解压**。没有该文件夹时可新建。升级时移出旧版积分商店 ZIP，只保留一个版本。已有角色、世界和积分可以继续使用。
3. 启动游戏并进入单人世界。左键点击画面中的积分余额浮标，就能打开对应分店。不需要安装其他 Mod。

**换语言：**游戏内换语言后可继续掉币、购币和拾取，无需重启游戏。此行为仅适用于积分商店的物品。

## 游玩

- **攒分：**符合掉落条件的怪物会掉实体积分币，拾取才记入当地岛型的账本。同角色、同世界内，同类型岛屿及其地上地下共用余额。普通怪、精英和 Boss 的基础奖励分别为 1、3、5 分；原版双倍战利品效果也会增加掉币。
- **找商品：**左栏切换分店。搜索只筛选当前分店，中文支持全拼和首字母，如 `shengminghua` 或 `smh`。悬停商品看名称；底栏显示余额、报价和必要的门槛。按 Enter 只确认搜索。
- **兑换：**左键点击商品格兑换一份。已访问的分店可远程兑换，但不能混用分店余额。Boss 商品和蓝图保留相应的原版解锁条件；灵魂还需要实际生效的真相效果。背包放不下的物品会掉在脚下。
- **转点：**默认 50 分兑换 10 枚积分币。把币带到目标岛，丢出再拾取，每枚给该岛的余额加 1 分。
- **浮标：**按住右键可拖动浮标。浮标只显示所在岛的分店，没有独立分店时显示主岛。其他余额可在店内切换分店查看，积分入账规则不变。商店与原版背包可独立开关。

## 可选设置

安装支持数字设置项的 SiRan's QoL 后，可在「模组设置 → 积分商店」修改商品价格倍率、三档掉币和积分币组价。不装 QoL 也可以修改 [示例 INI](point_shop.example.ini)：复制到 `%LOCALAPPDATA%\Tinkerlands\point_shop.ini` 后编辑，重启生效。每组固定 10 枚，组价最低 11 分。

分店结构参考 [Terraria Point Shop](https://github.com/487666123/PointShop)。拼音数据使用 [pypinyin](https://github.com/mozillazg/python-pinyin)，随包保留 [MIT 许可](third_party/LICENSE-pypinyin.txt)。

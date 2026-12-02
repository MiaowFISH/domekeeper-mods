# MineMap

为 Dome Keeper `5.0.8.14` 稳定版和 `5.0.9.8` staging 提供实时矿洞地图。

## 功能

- 右上角常驻小地图，位于游戏 FPS 文本下方，每 0.2 秒读取一次探索进度。
- 按 `M` 打开全屏地图，再按 `M` 或 `Esc` 关闭。
- 点击右上角小地图也能打开全屏地图。
- 只显示已经探索的格子，不揭示黑暗区域、隐藏矿物或未发现房间。
- 显示守护者位置与穹顶位置，玩家标记带有缓慢脉冲。
- 绘制使用游戏自带的 `minimap_tileset.tres`，风格与官方遥控站小地图一致。

## 安装

推荐把 Steam 游戏切到 `staging` 测试分支。这个分支默认启用 Mod Loader，首页“修改”入口也默认可见。

1. 关闭游戏。
2. 把 `Fish-MineMap-1.0.0.zip` 放进：

```text
<游戏目录>\mods\
```

3. 重新启动游戏。
4. 在首页左侧的“修改”菜单中确认 `MineMap` 已启用。

稳定 `5.0.8.14` 需要先打 pck 补丁启用 Mod Loader，并安装 `Fish-ShowModding` 显示入口。完整步骤见工作区的 `docs/01-how-to.md`。

## 操作

| 按键或操作 | 效果 |
|---|---|
| `M` | 打开或关闭全屏地图 |
| `Esc` | 全屏地图打开时关闭地图 |
| 鼠标左键点击小地图 | 打开全屏地图 |

## 行为说明

全屏地图打开时游戏不会暂停。单人模式与多人模式使用同一条绘制路径。多人对局中只读取本地地图实例中已经同步过来的探索数据。

地图边界会随着探索扩大后重新适配，始终把已探索区域完整放进小地图或全屏地图。

## 调研结论

制作前检查了创意工坊和公开代码：

- 创意工坊 `Mine Preview`（ID `3835177550`）提供矿洞内的轮廓预览，不会生成常驻实时小地图。
- `Ore Vision` 负责揭示矿物，不提供地图导航。
- GitHub 没有找到适用于 5.0 分支的公开实时小地图实现，也没有可以直接复用的完整模组。

因此本模组直接使用游戏内置的小地图图块资源、探索数据与地图坐标接口实现。

## 实现参考

- 游戏内置 `RemoteStationPopup.setupMinimap()` 提供了官方小地图的可见格子读取方式、资源编号与图块坐标映射。
- 游戏内置 `Map.getTileCoord()` 用于把守护者与穹顶的世界坐标转换为地图格。
- 图块资源直接读取游戏目录中的 `res://content/gadgets/remotecontrol/minimap_tileset.tres`，模组本身不复制官方美术资源。

## 兼容性

- 游戏版本：`5.0.8.14`、`5.0.9.8` staging
- Mod Loader：`7.0.0`
- staging 直接可用；稳定 `5.0.8.14` 需要 pck 补丁。
- 与其他只读取地图数据的模组兼容。

## 修复记录

- 修复新游戏进入关卡时不显示地图，只有保存退出重进后才出现的问题。后台预载 `LevelStage` 时 `level_ready` 会早于 `isInLevel()` 成立，现在会在 `stage_started` 时补挂地图层。

## 文件结构

- `manifest.json`
- `mod_main.gd`
- `README.md`
- `map/map_data_reader.gd`
- `map/map_canvas.gd`
- `map/map_markers.gd`
- `map/map_ui_style.gd`
- `map/mini_map.gd`
- `map/full_map.gd`
- `map/map_overlay.gd`

# 实时地图模组实施记录

## 适用范围

本记录对应 Dome Keeper `5.0.8.14` 稳定版、`5.0.9.8` staging、Mod Loader `7.0.0`、Godot `4.3.1` 自定义构建。

记录的正式产物是 `Fish-MineMap` 实时小地图模组，源码位于 `mods/Fish-MineMap/mods-unpacked/Fish-MineMap/`，安装包位于 `mods/Fish-MineMap/dist/Fish-MineMap-1.0.0.zip`。

## 调研结论

创意工坊的 `Mine Preview`（ID `3835177550`）只显示矿洞内的轮廓预览，不提供关卡内常驻小地图。

`Ore Vision` 会揭示矿物，不提供玩家位置、探索范围和地图导航。

公开 GitHub 仓库没有找到适用于 5.0 分支的实时小地图实现，也没有能够直接复用的完整模组。

游戏自身保留了完整的地图数据和小地图图块资源。制作前先查看 `RemoteStationPopup.setupMinimap()`、`Map.getTileCoord()`、`MapData` 和 `minimap_tileset.tres`，比从空白页面开始更可靠。

## 可复用实现

### 挂载到关卡

地图层只在关卡存在期间创建：

```gdscript
StageManager.connect("level_ready", _on_level_ready)
StageManager.connect("stage_started", _on_stage_started)
```

`StageManager.level_ready` 在关卡数据就绪后发出，`Level.stage` 是实际挂载 UI 的节点。新游戏和读档的时序不同：

```mermaid
sequenceDiagram
    participant L as LandingStage
    participant S as StageManager
    participant V as LevelStage
    participant M as Fish-MineMap

    L->>S: startStageInBackground("stages/level/level")
    S->>V: 实例化并加入场景树，process_mode=DISABLED
    Note over S: currentStage 仍是 LandingStage
    L->>S: playEndAnimation() / end()
    S->>V: activateStage() → build()
    V->>S: emit level_ready
    Note over S: 此时 isInLevel() == false
    S->>S: currentStage = LevelStage
    S->>M: emit stage_started
    Note over M: 此时才补挂 overlay
```

旧逻辑在 `level_ready` 里先检查 `StageManager.isInLevel()`，新游戏的 `level_ready` 发生在 `activateStage()` 的 `build()` 内，`currentStage` 还是 `LandingStage`，于是直接返回。真正进入关卡后，`stage_started` 只清空旧引用，没有补挂，地图就消失了。读档路径不经过后台预载，`level_ready` 时当前阶段已经是 `LevelStage`，所以以前只有读档正常。

修复后的挂载规则：

1. `level_ready` 只检查 `Level.stage` 是否有效，不再要求当前阶段已经是关卡。
2. `stage_started` 在 `isInLevel()` 为真时再尝试一次，覆盖后台预载和正常切关两条路径。
3. 同一个 `Level.stage` 上已有 overlay 时复用，不重复创建。
4. 切换到另一个关卡时释放旧 overlay，再挂到新舞台。

核心代码：

```gdscript
func _on_level_ready() -> void:
	_attach_overlay()


func _on_stage_started() -> void:
	if StageManager.isInLevel():
		_attach_overlay()
	else:
		overlay = null


func _attach_overlay() -> void:
	var level_stage: Node = Level.stage
	if not is_instance_valid(level_stage):
		return
	if is_instance_valid(overlay):
		if overlay.get_parent() == level_stage:
			return
		overlay.queue_free()
	var overlay_script: Script = load(OVERLAY_SCRIPT_PATH) as Script
	overlay = overlay_script.new() as CanvasLayer
	overlay.name = "FishMineMapOverlay"
	level_stage.add_child(overlay)
	ModLoaderLog.info("overlay attached", LOG_NAME)
```

模组把 `CanvasLayer` 加到 `Level.stage`，没有挂到标题场景或全局根节点。这样切出关卡时地图不会残留，下次进入关卡也能重新创建。

### 读取探索数据

`Level.map.visibleTileCoords` 的键是 `Vector2i` 地图格。官方小地图也从这个字典开始构建可见区域。

读取每个格子时依次检查：

```gdscript
var tile_data = Level.map.getTileData()
var biome: int = tile_data.get_biomev(coord)
var resource_id: int = tile_data.get_resourcev(coord)
```

`get_biomev(coord) < 0` 的格子没有有效地形，跳过。空矿洞格的资源编号使用官方常量 `20`，超出 TileSet 范围的编号也回退到 `20`。

官方 TileSet 是：

```text
res://content/gadgets/remotecontrol/minimap_tileset.tres
```

图块尺寸为 `4x4`，共 `90` 个图块。资源编号映射到图集坐标：

```gdscript
Vector2i(resource_id % 10, int(resource_id / 10.0))
```

直接使用官方 TileSet，可以避免复制美术资源，也能保持与遥控站小地图一致的视觉风格。

### 世界坐标转换为地图格

使用：

```gdscript
var coord: Vector2i = Level.map.getTileCoord(world_position)
```

不要自行复写坐标偏移。官方实现内部使用：

```gdscript
tileData.local_to_map(pos + mapToWorldOffset)
```

坐标偏移属于地图实现细节，调用 `getTileCoord()` 才能跟随版本变化。

### 玩家与穹顶标记

本地玩家通过 `Keepers.local.getAll()` 读取。玩家在穹顶内部时，世界坐标会落在没有地形的穹顶区域，直接换算会得到无效格。

处理方式是：

1. 通过 `tile_data.get_entry_coords(true)` 取得穹顶入口格。
2. 用玩家地图格的 `x` 坐标查找横向最近的入口格。
3. 把标记画在入口位置。

穹顶位置通过 `Level.getDomes()` 读取，同样使用入口格显示。

入口格是标记位置，不代表玩家已经离开穹顶。这个区别需要在绘制层处理，不需要修改游戏数据。

### 小地图布局

小地图使用 `Control.PRESET_TOP_RIGHT`，固定宽度 `248`、高度 `300`，右侧和顶部留出边距。

实测 `1920` 宽度下，游戏 `FpsLabel` 的矩形为：

```text
position=(1737, 0)
size=(143, 48)
```

小地图顶部从 `y=60` 开始，与 FPS 文本底部保留 `12` 像素间隔，同时保留右上方角标风格。

地图边界由所有已探索格、玩家标记和穹顶标记共同计算。每次边界变化时重新适配小地图和全屏地图，边界扩大不会把旧区域挤出画布。

### 刷新与输入

地图层每 `0.2` 秒读取一次数据。这个频率足以跟随挖掘进度，又不会每帧遍历全部可见格。

图层设置：

```gdscript
layer = 20
process_mode = Node.PROCESS_MODE_ALWAYS
```

输入处理使用 `_input()`：

- `M` 打开或关闭全屏地图。
- `Esc` 只在全屏地图打开时关闭地图。
- 关闭事件调用 `get_viewport().set_input_as_handled()`，避免 `Esc` 同时触发游戏暂停。
- 输入框获得焦点时不打开地图。
- 游戏暂停时隐藏小地图并关闭全屏地图。

全屏地图打开时游戏继续运行，没有暂停世界。

## Headless 验证

### 临时探针

正式实现前使用过独立探针模组：

```text
mods/Fish-MineMap/tests/probes/Probe-MapUI/
```

探针完成三类读取：

1. 用 `load(path)` 加载脚本，再通过 `get_script_method_list()`、`get_script_property_list()` 和 `get_script_signal_list()` 读取真实接口。
2. 实例化场景后递归遍历节点，记录节点名、类型、脚本路径、全局矩形、可见状态、鼠标过滤和锚点。
3. 加载 TileSet，记录图块尺寸、来源数量和图块总数。

探针输出写入 `user://map_ui_probe.log`。本次备份位于 `mods/Fish-MineMap/tests/state-backup/map_ui_probe.log`。

`FpsLabel` 的位置、`RemoteStationPopup` 的小地图构建方式、`MapData` 的接口和官方 TileSet 的结构都来自这次探测。探针模组同样只用于调查，归档后的 zip 位于 `mods/Fish-MineMap/tests/probes/Probe-MapUI-1.0.0.zip`，不要放进玩家模组目录。

### 测试脚手架

验证使用独立测试模组：

```text
mods/Fish-MineMap/tests/Fish-MineMapTest/
```

测试模组完成五件事：

1. 用 `PackedScene.take_over_path("res://stages/intro/IntroStage.tscn")` 替换开场场景，跳过开场动画。
2. 默认在标题场景调用 `continue_game("singleplayer")`，读取现有单人存档；带 `--new-game` 时走完整的单人新游戏流程。
3. 等待 `FishMineMapOverlay` 出现，读取 `get_debug_state()`。
4. 用 `Input.parse_input_event()` 注入 `M` 和 `Esc`，检查地图状态与游戏暂停状态。
5. 新游戏路径会等待 Loadout 初始化、调用 `startRun()`、等待 `generationFinished`，再调用 `playEndAnimation(true)`。

测试模组会把结果写入 `user://minemap_test.log`，同时输出到 stdout，最后用 `get_tree().quit()` 退出。

这个测试模组会跳过开场并自动退出游戏，不能放进正式安装包，也不能留在玩家的 `mods` 目录。

### 启动方式

已经验证可用的 PowerShell 启动方式。新游戏回归必须带上 `--` 后面的 `--new-game`，否则测试模组会走读档路径：

```powershell
$workspace = '<工作区>'
$gameDir = '<游戏目录>'
$exe = Join-Path $gameDir 'domekeeper.exe'
$stdout = Join-Path $workspace 'mods/Fish-MineMap/evidence/logs/newgame-stdout.log'
$stderr = Join-Path $workspace 'mods/Fish-MineMap/evidence/logs/newgame-stderr.log'

$process = Start-Process `
  -FilePath $exe `
  -ArgumentList '--headless','--','--new-game' `
  -WorkingDirectory $gameDir `
  -RedirectStandardOutput $stdout `
  -RedirectStandardError $stderr `
  -PassThru `
  -WindowStyle Hidden

$process.WaitForExit(120000)
$process.ExitCode
```

读档路径去掉 `--new-game`，并且需要有效的单人 autosave：

```powershell
-ArgumentList '--headless'
```

从启动到完成关卡测试通常需要约 `50` 秒。只等待 `20` 秒容易在关卡加载前误判失败。

不加载测试脚手架时，可以用 `--quit-after` 做启动检查：

```powershell
-ArgumentList '--headless','--quit-after','1800'
```

这种检查只验证模组清单、脚本预加载和启动流程。功能行为需要测试模组进入关卡后再验证。

### 断言内容

本次通过的核心断言包括：

- 已探索格数量大于 `0`。
- 玩家标记和穹顶标记都已生成。
- 小地图实际渲染的格子数等于读取到的格子数。
- 小地图默认可见，全屏地图默认关闭。
- 小地图画布尺寸和格子缩放有效。
- 按 `M` 后全屏地图打开，小地图隐藏。
- 全屏地图的格子尺寸大于小地图。
- 全屏地图渲染全部已探索格。
- 再按 `M` 后全屏地图关闭，小地图恢复。
- 按 `Esc` 可以关闭全屏地图。
- `Esc` 关闭地图后 `GameWorld.paused` 仍为 `false`。

最终新游戏样本数据为 `270` 个已探索格、`1` 个玩家标记、`1` 个穹顶标记，小地图画布 `216x168`，全屏地图画布 `1708x1525`。地图种子不同会改变已探索格数量，这些数值只用于判断状态是否合理，不应写成固定断言。

### 安装包校验

最终安装包共 `10` 个文件，根目录为 `mods-unpacked/Fish-MineMap/`，逐文件 SHA256 与源码一致。包内只包含正式模组，不包含测试脚手架、验证日志或本机路径。

重新打包会改变 zip 的字节内容和 SHA256，需要在打包后重新计算并同步本文档。

### 日志判断

主要证据：

```text
mods/Fish-MineMap/evidence/logs/newgame-final-stdout.log
mods/Fish-MineMap/evidence/logs/newgame-final-stderr.log
<游戏用户数据目录>\minemap_test.log（测试期间生成，验收后已清理）
<游戏用户数据目录>\logs\modloader.log
<游戏用户数据目录>\logs\godot.log
```

修复前对照：

```text
mods/Fish-MineMap/evidence/logs/newgame-before-fix-stdout.log
mods/Fish-MineMap/evidence/logs/newgame-before-fix-stderr.log
```

修复后较早一轮：

```text
mods/Fish-MineMap/evidence/logs/newgame-after-fix-stdout.log
mods/Fish-MineMap/evidence/logs/newgame-after-fix-stderr.log
```

`final-acceptance-round1-*` 是修复前的读档验收记录，只用于证明当时读档路径正常，不能代替新游戏回归结果。

正式包替换后的启动检查：

```text
mods/Fish-MineMap/evidence/logs/staging-final-smoke-stdout.log
mods/Fish-MineMap/evidence/logs/staging-final-smoke-stderr.log
```

启动日志的模组列表包含 `Fish-MineMap`，地图脚本没有出现解析错误或运行时错误。这项检查只覆盖清单加载和启动流程，关卡内行为仍以集成测试结果为准。

测试成功时 stdout 包含：

```text
[MineMapTest] RESULT PASS
```

进程退出码为 `0` 只能说明游戏正常退出，不能代替测试结果。需要同时检查 `RESULT PASS`、地图相关脚本错误和实际的游戏日志。

## 环境隔离与恢复

### 测试前备份

本轮 staging 回归测试前保存了：

```text
mods/Fish-MineMap/tests/staging-run-backup/
```

更早一轮完整验收的备份仍在：

```text
mods/Fish-MineMap/tests/state-backup/
```

需要重点恢复：

```text
savegame4_full.json
savegame4_full0.json
savegame4_full1.json
savegame4_full2.json
mod_user_profiles.json
tutorials.txt
options.txt
singleplayer/
```

新游戏测试会写存档槽和用户选项，过程中这些文件都可能被改写。测试结束后按哈希核对并恢复。

### 原有模组隔离

为了判断脚本错误是否来自地图模组，测试前把原有模组移出 `<游戏目录>/mods`，保存到工作区内的临时目录，并记录原始文件清单。

隔离运行只保留地图模组和测试模组，确认 `RESULT PASS`。随后把原有模组放回，再用完整模组组合运行一次，确认同时加载时地图仍然正常。

这种两层验证可以区分“地图模组自身失败”和“与原有模组组合后失败”。

### 启用状态维护

游戏通过 `mod_user_profiles.json` 保存启用状态。每个模组条目包含：

```json
{
  "is_active": true,
  "zip_path": "<游戏目录>/mods/Fish-MineMap-1.0.0.zip"
}
```

测试前先备份该文件，再按测试组合写入临时条目。测试过程中游戏可能重写这个文件，因此清理时不能直接复制测试开始前的旧文件覆盖，需要先确认原有模组条目仍然存在，再删除测试模组和失效探针条目。

最终启动检查应满足：

- `Fish-MineMap` 的 `is_active` 为 `true`。
- 原有模组条目仍保留。
- `Fish-MineMapTest` 和已经归档的探针模组不在列表中。
- 实际加载列表与 `mods` 目录中的 zip 一致。

### 测试后清理

清理顺序：

1. 从游戏 `mods` 目录删除测试模组 zip。
2. 恢复 `mod_user_profiles.json`，确认 `Fish-MineMap` 仍为 `is_active=true`，且 `Fish-MineMapTest` 不在列表中。
3. 恢复 `savegame4_full.json`、`savegame4_full0.json`、`savegame4_full1.json`、`savegame4_full2.json`、`tutorials.txt`、`options.txt` 和 `singleplayer/`。
4. 删除 `user://minemap_test.log`。
5. 放回原有模组，确认正式模组 zip 与 `dist` 目录内容哈希一致。
6. 用正式模组组合再启动一次，确认没有测试脚手架。

最终游戏 `mods` 目录应只有正式模组和原有模组。`Fish-MineMapTest-1.0.0.zip` 不属于交付内容。

本轮收尾已经移除测试 zip，恢复 `mod_user_profiles.json` 与存档、选项、教程文件，清理 `user://minemap_test.log`，并用只含正式模组的组合完成启动检查。`Fish-MineMap` 保持 `is_active=true`，测试模组不在加载列表中。

`Sachtleben-CustomMaps.zip` 本身声明只兼容 `4.2.2`，在 `5.0.8.14` 和 `5.0.9.8` 都会被 Mod Loader 拒绝加载。这个现象在本次任务之前就存在，恢复原目录时保留它，但不把它的加载错误算到地图模组上。

## 已知干扰项

以下日志不能单独判定地图模组失败：

### `res://mods-unpacked/` 目录错误

每次启动都会出现：

```text
ERROR ModLoader:Path: Encountered an error (Invalid parameter)
when attempting to open a directory, with the path: res://mods-unpacked/
```

即使模组已经加载并运行，这一行仍会出现。判断依据应放在模组加载列表、脚本错误和功能断言。

### Reimu 皮肤警告

`ferdyslab-ReimuSkin` 会产生无效 UID 警告，`Compiler bug: unresolved assign` 出现在皮肤资源加载附近。地图模组单独运行时没有这些错误，完整模组组合下地图测试仍然通过。

### 版本不兼容

Mod Loader 默认只比较主版本和次版本。`Sachtleben-CustomMaps` 声明兼容 `4.2.2`，当前游戏是 `5.0.9.8`，主版本 `4` 低于 `5`，会被拒绝。`5.0.8.14` 的声明可以在 `5.0.9.8` 上通过。不要把版本校验错误和脚本运行错误混在一起。

## 已验证与未验证

已验证：

- 新游戏从标题页进入 Loadout、生成关卡并直接挂载地图层，不需要保存退出重进。
- 修复前的读档路径曾通过验收；该路径在 `level_ready` 时已经是 `LevelStage`，不是本次问题的触发流程。
- 已探索格、玩家标记、穹顶标记读取正常。
- 小地图显示和全屏地图显示正常。
- `M` 打开、`M` 关闭、`Esc` 关闭正常。
- 关闭地图不会触发游戏暂停。
- 原有模组组合同时启用时地图仍可运行。
- 测试模组移除后正式安装包能够正常启动。
- 最终安装包已替换到本地模组目录，并通过 headless 启动检查。

未验证：

- 修复后的读档路径。本轮 staging 用户数据里没有有效的单人 autosave，继续游戏失败在存档加载阶段，不能算地图回归结果。
- 实际显示器上的最终视觉效果和不同分辨率下的位置。
- 多人对局的同步数据和远端玩家表现。
- 未来游戏版本的地图接口变化。
- 不同地图类型、特殊房间和极深矿洞下的边界表现。

## 复用顺序

下次制作同类模组，可以按这个顺序开始：

1. 搜索创意工坊和 GitHub，确认是否已有可用实现。
2. 反编译并搜索游戏内置实现，记录真实脚本、场景和资源路径。
3. 用临时探针模组导出脚本方法、场景树和控件矩形。
4. 把数据读取、绘制、输入和界面拆成独立模块。
5. 建立独立测试模组，同时覆盖读档和新游戏两条进入关卡的路径。
6. 先做地图模组单独运行，再叠加原有模组组合。
7. 备份存档、模组清单和启用状态。
8. 测试完成后恢复存档，移除测试模组，保留正式安装包。

## 产物索引

| 项目 | 路径 |
|---|---|
| 正式安装包 | `mods/Fish-MineMap/dist/Fish-MineMap-1.0.0.zip` |
| 模组源码 | `mods/Fish-MineMap/mods-unpacked/Fish-MineMap/` |
| 玩家说明 | `mods/Fish-MineMap/mods-unpacked/Fish-MineMap/README.md` |
| 集成测试模组 | `mods/Fish-MineMap/tests/Fish-MineMapTest/` |
| 新游戏回归输出 | `mods/Fish-MineMap/evidence/logs/newgame-final-stdout.log` |
| 修复前对照 | `mods/Fish-MineMap/evidence/logs/newgame-before-fix-stdout.log` |
| 历史读档验收 | `mods/Fish-MineMap/evidence/logs/final-acceptance-round1-stdout.log` |
| 正式包启动检查 | `mods/Fish-MineMap/evidence/logs/staging-final-smoke-stdout.log` |
| 测试前备份 | `mods/Fish-MineMap/tests/staging-run-backup/` |
| 正式产物校验 | `SHA256 DBAACFE43D1AEAA9E6561C28A2A4B27EBC0951D3E37562DF1BCD37B5F0BA1225` |

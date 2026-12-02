# 参考

## 路径

| 项目 | 路径 |
|---|---|
| 游戏目录 | `<游戏目录>` |
| 主 pck | `<游戏目录>\domekeeper.pck` |
| 本地模组 | `<游戏目录>\mods\*.zip`，只扫描目录顶层 |
| 创意工坊 | `<Steam创意工坊目录>\content\1637320\<物品ID>\*.zip` |
| 游戏用户数据 | `<游戏用户数据目录>` |
| Mod Loader 日志 | `<游戏用户数据目录>\logs\modloader.log` |
| Godot 日志 | `<游戏用户数据目录>\logs\godot.log` |
| 模组状态 | `<游戏用户数据目录>\mod_user_profiles.json` |
| 自有模组项目 | `mods/<命名空间>-<模组名>/` |
| 外部参考 | `references/` |

## zip 结构

压缩包根目录包含：

- `.godot/imported/`
- `mods-unpacked/Author-MyMod/manifest.json`
- `mods-unpacked/Author-MyMod/mod_main.gd`
- `mods-unpacked/Author-MyMod/overwrites.gd`
- `mods-unpacked/Author-MyMod/extensions/content/map/Map.gd`
- `mods-unpacked/Author-MyMod/assets/`
- `README.txt`

- `mods-unpacked/` 必须在 zip 根目录。
- 目录名用 `<Namespace>-<ModName>`。
- `manifest.json` 和 `mod_main.gd` 必需。
- `overwrites.gd` 可选，用于 `take_over_path()`。
- `extensions/` 下的路径对应 `res://` 原脚本路径。
- 带图片、字体、`.tres` 时把 `.godot/imported/` 一起打包。

## manifest 字段

| 字段 | 类型 | 说明 |
|---|---|---|
| `name` | String | 模组名 |
| `namespace` | String | 作者或组织前缀 |
| `version_number` | String | 模组版本 |
| `description` | String | 简短描述 |
| `website_url` | String | 可留空 |
| `dependencies` | Array | 依赖的模组 ID |
| `extra.godot.authors` | Array | 作者列表 |
| `extra.godot.tags` | Array | 标签，例如 `v5`、`skin` |
| `extra.godot.description_rich` | String | 长描述 |
| `extra.godot.optional_dependencies` | Array | 可选依赖 |
| `extra.godot.load_before` | Array | 加载顺序 |
| `extra.godot.incompatibilities` | Array | 不兼容模组 |
| `extra.godot.compatible_mod_loader_version` | Array | 当前用 `["7.0.0"]` |
| `extra.godot.compatible_game_version` | Array | 当前用 `["5.0.8.14", "5.0.9.8"]` |
| `extra.godot.config_schema` | Dictionary | 配置项，可留空 |

默认游戏版本校验只比较主版本和次版本，补丁号不参与。`5.0.8.14` 和 `5.0.9.8` 可以互相通过；`4.2.2` 会被拒绝。校验失败时不会执行 `mod_main.gd`。列出实际测试过的版本，比只写一个补丁号更清楚。

## 生命周期

| 阶段 | 位置 | 用途 |
|---|---|---|
| `_init()` | `mod_main.gd` | 尽早注册脚本替换 |
| `_ready()` | `mod_main.gd` | 注册 late extension、加入 `mod_init` 组、写日志 |
| `modInit()` | `mod_main.gd` | 所有模组加载后执行，适合 `Data.registerSkin()` |
| 脚本扩展 | `extensions/...` | 继承原脚本，覆写方法并调用 `super` |

`mod_main.gd` 加入 `mod_init` 组：

```gdscript
func _ready() -> void:
	add_to_group("mod_init")
```

## 脚本扩展

安装：

```gdscript
ModLoaderMod.install_script_extension(
	"res://mods-unpacked/Author-MyMod/extensions/content/map/Map.gd"
)
```

扩展：

```gdscript
extends "res://content/map/Map.gd"

func revealInitialState(start_vector: Vector2 = Vector2(0, -1)) -> void:
	super.revealInitialState(start_vector)
```

late extension 用于已经被其他脚本引用的类，例如 `Keeper2`：

```gdscript
func _ready() -> void:
	ModLoaderMod.install_script_extension(
		"res://mods-unpacked/Author-MyMod/extensions/content/keeper/keeper2/Keeper2.gd"
	)
```

## 常用 API

| API | 用途 |
|---|---|
| `ModLoaderMod.get_unpacked_dir()` | 获取 `res://mods-unpacked/` 路径 |
| `ModLoaderMod.install_script_extension(path)` | 安装脚本替换 |
| `ModLoaderLog.info(message, name)` | 写 Mod Loader 日志 |
| `Data.registerSkin(keeper_id, skin_id)` | 注册皮肤 |
| `Data.ofOr(key, default)` | 读模组数据 |
| `Data.apply(key, value)` | 写模组数据 |
| `GameWorld.unlockedSkins` | 已解锁皮肤表 |
| `GameWorld.unlockSkin(keeper_id, skin_id)` | 解锁皮肤 |

`Data.registerSkin()` 实际调用 `GameWorld.unlockSkin()`，在 `modInit()` 阶段执行最稳。

## 地图 API

| API | 用途 |
|---|---|
| `Level.map` | 当前关卡地图实例 |
| `Level.map.visibleTileCoords` | 已经记录的可见或已探索地图格 |
| `Level.map.getTileData()` | 取得 `MapData`，读取地形与资源 |
| `MapData.get_biomev(coord)` | 读取地形编号，负值表示没有有效地形 |
| `MapData.get_resourcev(coord)` | 读取资源编号，空矿洞使用 `20` 绘制 |
| `MapData.get_entry_coords(true)` | 读取穹顶入口格 |
| `Level.map.getTileCoord(world_position)` | 世界坐标转地图格 |
| `Keepers.local.getAll()` | 读取本地玩家 |
| `Level.getDomes()` | 读取当前关卡穹顶 |
| `res://content/gadgets/remotecontrol/minimap_tileset.tres` | 官方小地图 TileSet |

图块编号映射为 `Vector2i(resource_id % 10, int(resource_id / 10.0))`，官方图块尺寸为 `4x4`。

完整实现与验证方法见 [05-minemap.md](05-minemap.md)。

## 皮肤资源路径

v5 的 `Keeper.setSkin()`：

```gdscript
spriteframes-<skinId>-<colorId>.tres
```

`colorId` 常见为 `color0` 到 `color3`。`LoadoutKeeper` 默认 `skinId='skin0'`、`colorId='color0'`。

图标路径：

```text
res://content/icons/loadout_<keeperId>-<skinId>.png
res://content/icons/loadout_<keeperId>-<skinId>-<colorId>.png
```

皮肤 ID 用 `skinN`。`Utils.encode_skin_id()` 和 `LoadoutKeeper.serialize()` 都假设这个格式。

`overwrites.gd` 必须在成员变量里保存资源：

```gdscript
var _frames: Array[SpriteFrames] = []
var _icons: Array[Texture2D] = []
```

否则 `ResourceLoader.exists()` 会返回 `false`。

## 特性标签与配置

稳定 `5.0.8.14` 的 `project.binary` 里写入：

```text
steam,disable_mods
```

Mod Loader 的 `options.tres` 把 `disable_mods` 映射到 `dome_disable_mods` 配置。打了 pck 补丁后使用 `dome_default`：

```text
load_from_steam_workshop = false
load_from_local = true
load_from_unpacked = true
enable_mods = true
```

所以稳定分支补丁后本地 `mods/*.zip` 会加载，创意工坊目录仍然不会扫描。

`staging` 的 `dome_default.tres` 不同：

```text
load_from_steam_workshop = true
load_from_local = true
load_from_unpacked = true
enable_mods = true
```

`staging` 的构建特性没有激活 `disable_mods` 标签，所以不需要补丁，默认配置直接生效。如果 `staging` 的 `options.tres` 仍声明了 `disable_mods` 到 `dome_disable_mods` 的映射，那只是保留的覆盖规则，标签不存在时不会触发。

两个分支都只扫描目录顶层的 zip。创意工坊物品必须把 zip 放在物品目录顶层，本地 mods 也不能把 zip 再套一层文件夹。

## 按钮显示逻辑

```gdscript
if BuildCustomization.has_feature("disable_modding"):
	%ModdingButton.visible = false
```

```gdscript
features["disable_modding"] = seaven_platforms or OS.has_feature("disable_mods")
```

稳定 `5.0.8.14` 的标题场景里按钮默认 `visible=false`，没有代码把它设回 `true`。补丁只影响 `disable_mods`，按钮还需要 `Fish-ShowModding` 强制显示。

`staging` 的标题场景默认把入口显示出来。实测 `5.0.9.8` 启动时 `ModdingButton.visible=true`，不需要辅助模组。

## 版本

| 项目 | 版本 |
|---|---|
| Dome Keeper 稳定版 | `5.0.8.14` |
| Dome Keeper staging | `5.0.9.8` |
| Godot | `4.3.1` 自定义构建 |
| Mod Loader | `7.0.0` |
| 反编译工具 | GDRETools |

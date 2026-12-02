# 从零做一个最小模组

目标：做一个能在 v5 加载、能往日志里写一行内容的模组，并跑通完整流程。

这条教程假设你只改一个方法，不碰资源替换。资源替换和皮肤移植见 [01-how-to.md](01-how-to.md) 与 [04-notes.md](04-notes.md)。

## 准备

- Dome Keeper `staging` 测试分支（实测 `5.0.9.8`）或稳定版 `5.0.8.14`
- [DomeKeeperMods 的 Godot 4.3 构建](https://github.com/DomeKeeperMods/Docs/releases/tag/5.1)
- [GDRETools](https://github.com/bruvzg/gdsdecomp/releases)
- 一个能编辑文本的编辑器

优先使用 `staging`。这个分支默认启用 Mod Loader，扫描创意工坊物品和 `<游戏目录>\mods\*.zip`，首页“修改”入口也默认可见。稳定 `5.0.8.14` 需要先按 [01-how-to.md](01-how-to.md) 打 pck 补丁，再用 `Fish-ShowModding` 显示入口。

## 1. 反编译游戏

1. 打开 GDRETools。
2. `RE Tools` → `Recover Project`。
3. 选择 `<游戏目录>\domekeeper.pck`。
4. 勾选 `res://`，选择 `Full Recovery`，指定输出目录。
5. 用 DomeKeeperMods 的 Godot 4.3 构建导入反编译出的 `project.godot`。

只把反编译工程用于开发。不要把它提交到公开仓库，也不要分发。

## 2. 建模组目录

在反编译工程的 `res://mods-unpacked/` 下创建：

- `mods-unpacked/Fish-HelloWorld/manifest.json`
- `mods-unpacked/Fish-HelloWorld/mod_main.gd`
- `mods-unpacked/Fish-HelloWorld/extensions/content/map/Map.gd`

目录名用 `<Namespace>-<ModName>`。`namespace` 和 `name` 合起来是模组的唯一 ID。

## 3. 写 manifest

`manifest.json`：

```json
{
  "name": "HelloWorld",
  "namespace": "Fish",
  "version_number": "1.0.0",
  "description": "Logs a line when the map starts.",
  "website_url": "",
  "dependencies": [],
  "extra": {
    "godot": {
      "authors": ["Fish"],
      "optional_dependencies": [],
      "load_before": [],
      "incompatibilities": [],
      "compatible_mod_loader_version": ["7.0.0"],
      "compatible_game_version": ["5.0.8.14", "5.0.9.8"],
      "config_schema": {}
    }
  }
}
```

默认版本校验只比较主版本和次版本，补丁号不参与。`5.0.8.14` 和 `5.0.9.8` 都属于 `5.0`，写其中一个就能在另一个上通过校验。列出实际测试过的版本更清楚，也方便以后判断兼容范围。只写 `4.0` 的旧模组会被拒绝。

## 4. 写 mod_main.gd

`mod_main.gd` 负责安装脚本替换：

```gdscript
extends Node

const MOD_DIR: String = "Fish-HelloWorld"

var mod_dir_path: String = ""
var extensions_dir_path: String = ""

func _init() -> void:
	mod_dir_path = ModLoaderMod.get_unpacked_dir().path_join(MOD_DIR)
	extensions_dir_path = mod_dir_path.path_join("extensions")
	ModLoaderMod.install_script_extension(
		extensions_dir_path.path_join("content/map/Map.gd")
	)

func _ready() -> void:
	ModLoaderLog.info("Hello World ready", "Fish-HelloWorld:Main")
```

局部变量写成显式类型。这个自定义构建的脚本解析器对 `:=` 推断有过报错记录，显式类型更稳。

## 5. 写扩展脚本

`extensions/content/map/Map.gd`：

```gdscript
extends "res://content/map/Map.gd"

func revealInitialState(start_vector: Vector2 = Vector2(0, -1)) -> void:
	super.revealInitialState(start_vector)
	print("[HelloWorld] map revealed from ", start_vector)
```

扩展脚本必须继承原脚本，路径和 `res://` 下的原路径一致。调用 `super` 保留原逻辑。

## 6. 打包

zip 的根目录必须直接包含 `mods-unpacked/`：

压缩包根目录：

- `mods-unpacked/Fish-HelloWorld/manifest.json`
- `mods-unpacked/Fish-HelloWorld/mod_main.gd`
- `mods-unpacked/Fish-HelloWorld/extensions/content/map/Map.gd`

如果模组带图片、字体或 `.tres`，把 `.godot/imported/` 一起打进去。导出的游戏不能现场导入 PNG。

## 7. 安装

先关闭游戏，把 zip 放进：

```text
<游戏目录>\mods\
```

重新启动游戏。`staging` 会直接加载，并默认把新模组登记为启用；如果之前在“修改”里关过它，重新勾选一次。

稳定 `5.0.8.14` 还要先打 pck 补丁，并安装 `Fish-ShowModding` 显示首页入口。完整步骤见 [01-how-to.md](01-how-to.md)。

## 8. 看日志

```text
<游戏用户数据目录>\logs\godot.log
<游戏用户数据目录>\logs\modloader.log
```

`godot.log` 里应该能看到：

```text
[HelloWorld] map revealed from (0, -1)
```

`modloader.log` 里出现版本不兼容、manifest 解析失败或模组被禁用时，按 [02-troubleshooting.md](02-troubleshooting.md) 处理。

## 9. 在编辑器里调试

反编译工程里打开：

```text
res://addons/mod_loader/options/profiles/current.tres
```

勾选 `enable_mods`，然后按 F5 直接运行工程。这样不用每次打包 zip。

游戏自带 `mod_tool` 插件，可在 `项目设置 → 插件` 里启用，用于打包和编辑 manifest。

## 下一步

- 替换资源、移植旧模组：看 [01-how-to.md](01-how-to.md)。
- 皮肤、`Data`、脚本生命周期：看 [03-reference.md](03-reference.md)。
- v5 的加载机制和按钮问题：看 [04-notes.md](04-notes.md)。

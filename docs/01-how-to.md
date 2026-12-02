# 操作指南

## 选择运行分支

先确认游戏跑在哪个分支。两条路径的安装方式不同：

| 分支 | 模组加载 | 创意工坊 | 游戏目录 `mods` | 首页“修改”入口 |
|---|---|---|---|---|
| `staging` | 默认启用 | 自动扫描 | 扫描 `*.zip` | 默认可见 |
| 稳定 `5.0.8.14` | 需要 pck 补丁 | 默认不扫描 | 补丁后扫描 `*.zip` | 需要 `Fish-ShowModding` |

能切分支时优先用 `staging`。它不需要改 `domekeeper.pck`：订阅创意工坊物品，或把本地 zip 放进 `mods`，然后重启游戏即可。

### 切换到 staging

在 Steam 库里右键 Dome Keeper，打开“属性” → “测试版”，选择 `staging`，等待 Steam 完成更新。启动后版本号应为 `5.0.9.8` 或当前 staging 提供的新版本。

## 启用模组加载（稳定 5.0.8.14）

`staging` 不需要本节操作。稳定 `5.0.8.14` 的 `project.binary` 里写入了自定义特性标签 `disable_mods`，Mod Loader 读到这个标签后会切换到 `dome_disable_mods` 配置，直接停止加载。

创意工坊物品里的 `enable-mods.bat` 做的是：

1. 关闭游戏。
2. 在 `domekeeper.pck` 里搜索 `steam,disable_mods`。
3. 把最后一个字符改成 `x`，得到 `steam,disable_modx`。
4. 复制该物品自带的模组 zip 到 `<游戏目录>\mods\`。

`5.0.8.14` 里这个字符串位于 `domekeeper.pck` 绝对偏移 `1249683080`。不要把这个偏移写死到自己的脚本里，按字符串搜索更稳。

补丁只让 Mod Loader 运行，不负责显示首页按钮。稳定分支的入口问题见 [04-notes.md](04-notes.md)。

## 安装本地模组

1. 关闭游戏。
2. 把 zip 放进 `<游戏目录>\mods\`。
3. 重新启动游戏。
4. 在首页“修改”里确认模组已启用。新 zip 默认是启用状态。

不要解压到 `mods` 下，Mod Loader 只扫描目录顶层的 `*.zip`。已经在运行的游戏不会发现新放进来的文件。

## 安装创意工坊模组

`staging` 的 `dome_default.tres`：

```text
load_from_steam_workshop = true
load_from_local = true
load_from_unpacked = true
```

在 Steam 创意工坊订阅模组，确认下载完成后重启游戏。Mod Loader 会扫描：

```text
<Steam创意工坊目录>\content\1637320\<物品ID>\*.zip
```

zip 必须直接放在物品目录顶层。只有散开的文件夹、没有 zip 的物品不会被这条扫描路径发现。

稳定 `5.0.8.14` 的默认配置是 `load_from_steam_workshop = false`，所以订阅不会自动生效。把创意工坊物品目录里的模组 zip 复制到 `<游戏目录>\mods\`。如果物品目录里没有现成 zip，按 [03-reference.md](03-reference.md) 的结构自己打包。

## 显示首页的模组按钮

`staging` 的标题场景默认显示入口，实测 `ModdingButton.visible` 为 `true`。

稳定 `5.0.8.14` 的 `TitleStage` 只会在 `BuildCustomization.disable_modding` 为真时把按钮隐藏，没有任何代码把它重新设为可见。导出的场景里按钮默认就是 `visible=false`，所以只打 pck 补丁仍然看不到。

`Fish-ShowModding` 会在标题场景加载后强制显示：

```gdscript
extends Node

func _ready() -> void:
	_poll()

func _poll() -> void:
	for i in range(40):
		await get_tree().create_timer(0.25).timeout
		var button: Button = get_tree().root.find_child("ModdingButton", true, false) as Button
		if button != null:
			button.visible = true
			return
```

中文界面把这个按钮译成“修改”，找 “MOD” 会错过。

稳定分支也可以用等效的本地模组完成同样的事情。`staging` 不需要安装它。

## 移植 v4 模组到 v5

按这个顺序检查，能减少来回试错：

1. `manifest.json`
   - `compatible_game_version` 改成 `["5.0.8.14", "5.0.9.8"]`
   - `compatible_mod_loader_version` 改成 `["7.0.0"]`
2. 脚本签名
   - 对照 v5 的原脚本，确认方法还在、参数数量一致。
   - 删掉或改写 v5 已删除的方法，例如 `AmmoPath.propertyChanged`。
3. 资源路径
   - v5 的 `Keeper.setSkin()` 会拼接 `spriteframes-<skinId>-<colorId>.tres`。
   - 颜色通常有 `color0` 到 `color3`，只覆盖不带颜色后缀的路径不够。
4. 皮肤 ID
   - 使用 `skinN` 这样的数字形式。
   - `Utils.encode_skin_id()` 执行 `int(skin_id.lstrip("skin"))`，任意字符串会在存档或联机序列化时退回 `skin0`。
5. 资源覆盖
   - `take_over_path()` 之后把资源保存在成员变量里。
   - 局部变量离开作用域后资源会被释放，`ResourceLoader.exists()` 会返回 `false`。
6. 导入资源
   - `.godot/imported/` 一起打包，否则 `.png`、`.ttf` 在导出游戏里加载失败。
7. 日志
   - 每次改动后重启一次，分别看 `modloader.log` 和 `godot.log`。
   - 版本不兼容、脚本解析错误、资源缺失都在这两个文件里。

## 打包带导入资源的模组

压缩包根目录包含：

- `.godot/imported/`
- `mods-unpacked/Author-MyMod/manifest.json`
- `mods-unpacked/Author-MyMod/mod_main.gd`
- `mods-unpacked/Author-MyMod/extensions/`
- `mods-unpacked/Author-MyMod/assets/`

zip 根目录直接放 `.godot/` 和 `mods-unpacked/`。不要把 `mods-unpacked` 再多套一层文件夹。

## 回退

- `staging`：删除 `mods` 里的 zip，或在 Steam 取消创意工坊订阅，然后重启。不需要回退 pck。
- 稳定 `5.0.8.14`：换回原始模组 zip，删除新增的辅助模组；运行 `enable-mods.bat -Revert`，或在 Steam 里“验证游戏文件完整性”恢复 pck。
- 回退所有模组状态：退出游戏，删除 `mod_user_profiles.json`，启动后重新启用。
- 稳定分支更新游戏后先重跑补丁，再检查 manifest 的兼容版本。

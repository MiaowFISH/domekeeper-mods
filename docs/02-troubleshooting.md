# 常见问题与排查

## 先看哪里

两个日志：

```text
<游戏用户数据目录>\logs\modloader.log
<游戏用户数据目录>\logs\godot.log
```

- `modloader.log`：manifest 解析、版本校验、模组启用状态、加载器自身的错误。
- `godot.log`：脚本解析错误、运行时错误、`print()` 输出、资源缺失。

模组启用状态：

```text
<游戏用户数据目录>\mod_user_profiles.json
```

`is_active` 为 `false` 时，游戏内“修改”列表里会显示为未启用。

## 症状速查

| 症状 | 常见原因 | 处理 |
|---|---|---|
| 首页没有“修改”按钮 | 稳定 `5.0.8.14` 的场景默认隐藏，或游戏还在稳定分支 | staging 检查分支；稳定版安装 `Fish-ShowModding` |
| 模组不出现在列表 | zip 结构不对、manifest 解析失败、游戏没重启 | 检查 zip 根目录、重启一次、看 `modloader.log` |
| 列表里有但未启用 | `is_active=false` | 在“修改”里启用，或编辑 `mod_user_profiles.json` |
| 提示版本不兼容 | `compatible_game_version` 的主版本或次版本低于当前游戏 | 改成 `["5.0.8.14", "5.0.9.8"]` |
| 创意工坊订阅没反应 | staging 物品里没有顶层 zip；稳定版默认不扫描创意工坊 | staging 检查物品目录；稳定版把 zip 复制到 `mods` |
| 脚本报 `not found in base self` | 基类方法已删除或改名 | 对照 v5 原脚本，删掉或改写覆写 |
| `ResourceLoader.exists()` 返回 `false` | `take_over_path` 的资源没有被持有 | 用成员变量保存资源 |
| 皮肤选完变回默认 | 皮肤 ID 不是数字形式 | 改成 `skinN` |
| 装填球没有换皮 | 节点路径变化 | 用 `AmmoPath/ReloadSphere` |
| 稳定版游戏更新后模组全失效 | `domekeeper.pck` 被覆盖 | 重跑 `enable-mods.bat` |
| 打补丁后游戏起不来 | pck 被改坏 | Steam“验证游戏文件完整性” |
| 新游戏没有地图，读档才有 | 旧版地图层在后台预载时被 `isInLevel()` 拦掉 | 更新 Fish-MineMap，见 [05-minemap.md](05-minemap.md) |

## 具体案例

### 补丁是否生效

`modloader.log` 里出现：

```text
Options override feature tag "disable_mods" does not apply, skipping.
```

说明 `OS.has_feature("disable_mods")` 是 `false`。staging 天然如此；稳定分支出现这行说明 pck 补丁已经生效。

稳定分支如果仍然出现 `dome_disable_mods` 或“模组已禁用”，补丁没打上，或者游戏从另一个安装目录启动。

### staging 模组不加载

按顺序检查：

1. Steam 游戏属性里的测试分支是 `staging`，不是“无”。
2. 游戏目录下有 `mods`，zip 直接放在这一层，没有多套一层文件夹。
3. 创意工坊物品已经下载完成，且物品目录顶层有 `*.zip`。
4. `mod_user_profiles.json` 里对应条目 `is_active` 为 `true`。
5. `modloader.log` 里没有 manifest 解析失败或版本校验失败。

staging 的默认配置是 `enable_mods=true`、`load_from_steam_workshop=true`、`load_from_local=true`，不需要 pck 补丁。加了 zip 之后必须重启游戏，运行中的进程不会重新扫描。

### 版本不兼容

`modloader.log` 里会出现：

```text
Unable to activate mod "ferdyslab-ReimuSkin"
```

旧的 `reimu.zip` 只写了：

```json
"compatible_game_version": ["4.0"]
```

当前 `5.0` 分支可以使用：

```json
"compatible_game_version": ["5.0.8.14", "5.0.9.8"]
```

默认校验只比较主版本和次版本，补丁号不参与。`5.0.8.14` 的声明在 `5.0.9.8` 上仍然通过；`4.2.2` 会被拒绝。不要把它理解成逐字符精确匹配。

### 模组在列表里但启动后没效果

先看 `mod_user_profiles.json`：

```json
"ferdyslab-ReimuSkin": {
  "is_active": false
}
```

如果之前手动关过这个模组，替换 zip 后它仍会保持未启用。到首页“修改”里勾选启用，再按游戏提示重启一次。

### `ResourceLoader.exists()` 返回 false

症状：`DeviceselectionStage` 认为皮肤不存在，直接把自定义皮肤过滤掉。

原因通常是：

```gdscript
var frames: SpriteFrames = base_frames.duplicate()
frames.take_over_path("res://content/keeper/keeper2/spriteframes-skin9-color0.tres")
```

`frames` 是局部变量，离开作用域后资源被释放，路径也就不存在了。

修复：

```gdscript
var _frames: Array[SpriteFrames] = []

for i in range(4):
	var frames: SpriteFrames = base_frames.duplicate() as SpriteFrames
	frames.take_over_path("res://content/keeper/keeper2/spriteframes-skin9-color" + str(i) + ".tres")
	_frames.append(frames)
```

图标同理。

### 皮肤 ID 导致存档回退

v5 的序列化假设皮肤 ID 是 `skinN`：

```gdscript
static func encode_skin_id(skin_id: String) -> int:
	return int(skin_id.lstrip("skin"))
```

`ferdyslab_ReimuSkin` 会被解析成 `0`，存档或联机同步后退回 `skin0`。

自定义皮肤用 `skin9` 这类未被占用的数字 ID。

### `Function xxx() not found in base self`

这个错误通常表示：

1. 覆写的方法在 v5 基类里已经不存在。
2. 方法体里有更早的解析错误，导致后面的函数没有被注册。
3. 参数数量或类型和基类不一致。

优先检查 v5 原脚本。用 GDRETools 反编译后搜索方法名。`AmmoPath.propertyChanged` 就是 v5 已删除的方法，改用 `start` 或 `onRemainingSpheresChanged`。

如果方法明明存在，检查方法体里的 `:=` 推断、链式调用和 `await`。把局部变量改成显式类型，把复杂表达式拆开，能绕开这个自定义构建的解析问题。

### `Compiler bug: unresolved assign`

这类行不一定来自你的模组。先看它前面的文件路径和堆栈，确认是 `mods-unpacked/...` 还是游戏原脚本。

如果是自己的脚本：

- 局部变量写显式类型，例如 `var file: FileAccess = ...`。
- 避免在 `await` 前后使用复杂的类型推断。
- 把长表达式拆成几行。

### `ModdingButton` 找不到

`TitleStage` 里的节点是 `ModdingButton`，中文显示为“修改”。如果脚本里 `find_child("ModdingButton", true, false)` 返回 `null`，检查：

- 标题场景是否已经加载完成。用轮询或 `await process_frame`。
- 是否在 `get_tree().root` 下搜索，而不是只搜当前场景。
- 是否在场景切换的瞬间执行，节点还没加入。

### 游戏更新后补丁失效

稳定分支更新会替换 `domekeeper.pck`。重新运行创意工坊里的 `enable-mods.bat`，再检查 manifest 的 `compatible_game_version`。

Steam“验证文件完整性”也会恢复原 pck。

`staging` 不需要这个补丁。切回稳定分支后如果模组失效，先检查是不是分支被切回去了。

### 多人模式和成就

稳定 `5.0.8.14` 默认关闭模组入口，原因之一是多人模式稳定。`staging` 虽然恢复加载能力，也不要假设多人、成就和排行榜仍然正常。需要干净环境时，staging 移除 `mods` 里的模组并取消订阅；稳定版用 Steam 验证恢复 pck。

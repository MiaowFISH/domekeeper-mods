# v5 加载机制与实战经验

## 官方状态

稳定 `5.0.8.14` 仍然默认关闭模组加载，首页“修改”入口也被场景默认值隐藏。`staging` 测试分支已经恢复了模组能力：Mod Loader 默认启用，创意工坊和本地 zip 都会被扫描，入口默认可见。

稳定分支的关闭状态来自构建标记和场景默认值，不代表代码被删掉。Mod Loader、`ModdingPopup`、`ModdingButton`、`mod_tool` 仍然在 `domekeeper.pck` 里。

## 加载链路

```mermaid
flowchart TD
    A["启动游戏"] --> B{"运行分支"}
    B -->|"staging"| C["dome_default"]
    C --> D["enable_mods = true"]
    D --> E["扫描 游戏目录/mods/*.zip"]
    D --> F["扫描 创意工坊物品顶层 *.zip"]
    D --> G["标题场景入口默认可见"]
    B -->|"稳定 5.0.8.14"| H["project.binary: steam,disable_mods"]
    H -->|"1 字节 pck 补丁"| I["project.binary: steam,disable_modx"]
    I --> J["dome_default"]
    J --> K["扫描 游戏目录/mods/*.zip"]
    J --> L["创意工坊 = false"]
    J --> M["场景入口默认 visible=false"]
    M --> N["Fish-ShowModding 强制 visible=true"]
```

两个容易混淆的点：

1. `disable_mods` 控制 Mod Loader 是否运行。`staging` 没有激活这个构建特性，稳定 `5.0.8.14` 有。
2. `disable_modding` 控制标题场景是否隐藏按钮。

稳定分支的补丁只解决第一层。按钮还有第二层：导出的场景把 `ModdingButton.visible` 默认设成了 `false`，`TitleStage` 只会在 `disable_modding` 为真时再次设为 `false`，没有任何代码把它设回 `true`。`staging` 的导出场景默认可见，所以没有第二层问题。

稳定 `5.0.8.14` + `Fish-ShowModding` 的实测日志：

```text
disable_modding=false  disable_mods=false  was_visible=false  now_visible=true
in_tree=true  parent=AdditionalButtons  parent_visible=true
```

## pck 补丁（稳定 5.0.8.14）

`staging` 不需要本节操作。

`5.0.8.14` 的 `project.binary` 里，自定义特性标签是：

```text
steam,disable_mods
```

补丁把它改成：

```text
steam,disable_modx
```

文件绝对偏移 `1249683080`，只改一个字节。Mod Loader 读不到 `disable_mods`，就会使用 `dome_default` 配置，本地 `mods/*.zip` 开始被扫描。

不要把这个偏移写死。游戏更新后偏移会变，按字符串搜索更稳。更新或 Steam 验证文件完整性之后需要重跑。

## 创意工坊

`staging` 默认配置：

```text
load_from_steam_workshop = true
load_from_local = true
load_from_unpacked = true
```

订阅完成后重启游戏，Mod Loader 会扫描：

```text
<Steam创意工坊目录>\content\1637320\<物品ID>\*.zip
```

zip 必须在物品目录顶层。只有散开的目录内容时，不会被这条扫描路径发现。

稳定 `5.0.8.14` 默认配置：

```text
load_from_steam_workshop = false
load_from_local = true
load_from_unpacked = true
```

稳定分支订阅创意工坊物品不会自动加载。把物品目录里的 zip 复制到 `<游戏目录>\mods\`。如果物品没有现成 zip，自己按 [03-reference.md](03-reference.md) 的结构打包。

## 按钮和中文译名

中文界面把 “Modding” 译成“修改”。找 “MOD” 会错过。按钮在 `AdditionalButtons` 下，父节点本身是可见的。

`staging` 默认显示入口，不需要辅助模组。稳定 `5.0.8.14` 可以用 `Fish-ShowModding` 强制显示：

```gdscript
var button: Button = get_tree().root.find_child("ModdingButton", true, false) as Button
button.visible = true
```

轮询几次，避免标题场景还没加载完。

## Reimu 皮肤移植记录

旧模组是 v4 的 `ferdyslab-ReimuSkin`，manifest 只兼容 `4.0`。移植到当前 5.0 分支时改了这些地方。

### 1. 版本声明

```json
"compatible_mod_loader_version": ["7.0.0"],
"compatible_game_version": ["5.0.8.14", "5.0.9.8"]
```

不改这个，`4.0` 的主版本低于当前 `5.0`，Mod Loader 会拒绝，`mod_main.gd` 不会执行。默认校验只比较主版本和次版本，所以 `5.0.8.14` 也能在 `5.0.9.8` 上通过。列出两个版本是为了让兼容范围更直观。

### 2. 皮肤 ID 改成数字

旧 ID 是 `ferdyslab_ReimuSkin`。v5 的 `Utils.encode_skin_id()`：

```gdscript
static func encode_skin_id(skin_id: String) -> int:
	return int(skin_id.lstrip("skin"))
```

`LoadoutKeeper.serialize()` 还会用 `encode_u8` 写这个整数。任意字符串会被解析成 `0`，存档或联机同步后退回 `skin0`。

移植版用 `skin9`。

### 3. 颜色后缀

v5 的 `Keeper.setSkin(skinId, colorId)` 拼接：

```text
spriteframes-<skinId>-<colorId>.tres
```

默认 `colorId='color0'`，游戏里存在 `color0` 到 `color3`。只覆盖不带颜色后缀的旧路径不够。

移植版为四个颜色各复制一份 `SpriteFrames`：

```gdscript
var _frames: Array[SpriteFrames] = []

for i in range(4):
	var frames: SpriteFrames = base_frames.duplicate() as SpriteFrames
	frames.take_over_path("res://content/keeper/keeper2/spriteframes-skin9-color" + str(i) + ".tres")
	_frames.append(frames)
```

### 4. `take_over_path` 的资源必须被持有

这是最容易漏的一处。写成局部变量时：

```gdscript
var frames: SpriteFrames = base_frames.duplicate()
frames.take_over_path(...)
```

函数结束后资源被释放，`ResourceLoader.exists()` 返回 `false`。`DeviceselectionStage` 会认为皮肤不存在，直接把自定义皮肤过滤掉。

用成员数组保存引用后，八个路径全部返回 `true`：

```text
frames color0: true
icon   color0: true
...
```

### 5. `setSkin` 参数数量

旧扩展：

```gdscript
func setSkin(skinId: String) -> void:
	super(skinId)
```

v5 的 `LoadoutKeeperSpawner` 会传两个参数：

```gdscript
setSkin(skinId, colorId)
```

移植版：

```gdscript
func setSkin(skinId: String, colorId: String = self.colorId) -> void:
	super(skinId, colorId)
```

### 6. `AmmoPath.propertyChanged` 已删除

旧扩展覆写 `propertyChanged`，v5 的 `AmmoPath` 没有这个方法。改成：

```gdscript
func start(_keeper: Keeper2, _playerId: String) -> void:
	super(_keeper, _playerId)
	_apply_skin()

func onRemainingSpheresChanged(newValue: int) -> void:
	super(newValue)
	_apply_skin()
```

### 7. 装填球路径

v5 的 `Keeper2` 下是 `AmmoPath`，`AmmoPath` 自己持有 `ReloadSphere`。路径是：

```text
AmmoPath/ReloadSphere
```

旧模组里的 `PinballAmmo/ReloadSphere` 找不到节点。

### 8. 图标也要分颜色

`DeviceselectionStage` 加载：

```text
loadout_keeper2-skin9-color0.png
```

`MultiplayerloadoutStage` 加载不带颜色的：

```text
loadout_keeper2-skin9.png
```

两种路径都要覆盖。

### 9. 注册和校验

```gdscript
func modInit() -> void:
	Data.registerSkin("keeper2", "skin9")
```

注册后 `GameWorld.unlockedSkins["keeper2"]` 会包含 `skin9`。用日志确认：

```text
registered=true
```

### 10. 动画名

v5 的守护者动画包括：

```text
default
charge
charge_buffed
pull
push_left
push_left_buffed
push_right
push_right_buffed
push_up
push_up_buffed
push_down
push_down_buffed
```

弹球：

```text
creating
empty
ready
vanish
```

移植版的自定义帧与这些名字一致。名字一致不代表像素偏移一定正确，仍然需要进游戏看。

## 已验证和未验证

已验证：

- `staging` 默认启用 Mod Loader，本地 `mods/*.zip` 正常加载，不需要 pck 补丁。
- 稳定 `5.0.8.14` 的 pck 补丁生效，Mod Loader 运行。
- 本地 zip 被扫描，`DSH-OreVision` 实际修改了地图。
- Reimu 模组通过版本校验，`modInit` 执行，`registered=true`。
- 四套 `spriteframes` 和四套图标 `ResourceLoader.exists()` 为 `true`。
- 没有脚本解析错误，只有旧资源 UID 警告。

未验证：

- 创意工坊实际订阅物品的下载与加载。当前测试环境没有可复现的订阅物品，只确认了 `staging` 的扫描配置和本地 zip 路径。
- 皮肤在游戏里的像素级效果。
- 多人模式下的 ID 序列化和同步。
- 未来 staging 更新后的配置变化。
- 未来稳定分支更新后的 pck 格式。

## 经验

- 先看日志，再改代码。`modloader.log` 和 `godot.log` 分工不同。
- 每次只改一个点，改完重启一次。新增 zip 需要重启才会被扫描。
- 替换 zip 前关闭游戏。
- 稳定分支修改 pck 前备份，更新后重跑补丁。
- 局部变量用显式类型。这个自定义 Godot 构建的脚本解析器对 `:=` 推断有过不稳定表现。
- `take_over_path` 的资源要有长期引用。
- 自定义皮肤 ID 用 `skinN`。
- 旧模组的覆写方法要逐个对照 v5 原脚本，不能只看 manifest 版本号。
- 不要分发游戏原始资源或反编译工程。

## 待确认

- staging 转正后，稳定分支的 `disable_modding` 和场景默认值会不会一起改回来。
- 未来版本是否继续使用 `spriteframes-<skinId>-<colorId>.tres` 的命名。
- 自定义皮肤在多人模式里是否需要额外的 ID 映射。
- 中文界面是否会给自定义皮肤补本地化名称。

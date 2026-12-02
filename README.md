# Dome Keeper 模组工作区

适用分支：

- `staging` 测试分支：实测 Dome Keeper `5.0.9.8`，模组加载、创意工坊扫描和首页入口默认开启。
- 稳定分支：Dome Keeper `5.0.8.14`，需要 pck 补丁和按钮辅助模组。

两个分支都使用 Godot `4.3.1` 自定义构建和 Mod Loader `7.0.0`。

## 运行分支

| 分支 | 模组加载 | 创意工坊 | 游戏目录 `mods` | 首页“修改”入口 |
|---|---|---|---|---|
| `staging` | 默认启用 | 自动扫描物品目录顶层的 `*.zip` | 扫描 `*.zip` | 默认可见 |
| 稳定 `5.0.8.14` | 需要 pck 补丁 | 默认不扫描，需要把 zip 复制到 `mods` | 补丁后扫描 `*.zip` | 需要 `Fish-ShowModding` |

新环境优先切到 Steam 的 `staging` 分支。补丁方案仍然保留，用于稳定分支或无法切分支的回退场景。

## 目录

| 目录 | 用途 |
|---|---|
| `docs/` | 自有文档，文件名按阅读顺序编号 |
| `mods/` | 自有模组项目，包含源码、构建产物、测试和验证证据 |
| `references/` | 外部参考，包含上游源码、外部文档、第三方模组和工具 |

文档与代码只使用相对路径或占位符，不记录本机实际路径。

## 文档索引

| 文件 | 类型 | 用途 |
|---|---|---|
| [00-tutorial.md](docs/00-tutorial.md) | 教程 | 从零做一个最小模组 |
| [01-how-to.md](docs/01-how-to.md) | 操作指南 | 启用、安装、移植、打包、回退 |
| [02-troubleshooting.md](docs/02-troubleshooting.md) | 故障排查 | 症状、原因、修复 |
| [03-reference.md](docs/03-reference.md) | 参考 | 路径、manifest、生命周期、API |
| [04-notes.md](docs/04-notes.md) | 解释 | v5 加载机制、按钮问题、移植经验 |
| [05-minemap.md](docs/05-minemap.md) | 解释与参考 | 实时地图的调研、内部接口、headless 验证与环境恢复 |

## 模组项目

- `mods/Fish-MineMap/`：实时小地图与全屏地图模组。
- `mods/Fish-ShowModding/`：恢复 v5 首页模组入口的辅助模组。

项目目录约定：

| 目录 | 用途 |
|---|---|
| `mods-unpacked/` | 可直接打包的模组源码 |
| `dist/` | 构建产物 |
| `tests/` | 集成测试、探针和测试状态备份 |
| `evidence/` | 验收日志与验证记录 |

## 外部参考

- `references/upstream/domekeeper-5.0.9.8-staging/`：staging 分支的反编译脚本与模组加载配置。
- `references/upstream/domekeeper-5.0.8.14/`：反编译出的游戏脚本与导出日志。
- `references/docs/domekeeper-modding-wiki/`：社区模组开发 wiki。
- `references/third-party-mods/DSH-OreVision/`：矿石显形模组的原始版本、本地移植版和探针。
- `references/third-party-mods/flantor-StoryMode/`：第三方故事模式源码。
- `references/tools/gdre-2.7.4/`：反编译工具与压缩包。

## 路径约定

| 占位符 | 含义 |
|---|---|
| `<工作区>` | 当前仓库根目录 |
| `<游戏目录>` | Dome Keeper 安装目录 |
| `<游戏用户数据目录>` | 保存日志、存档和模组启用状态的数据目录 |
| `<Steam创意工坊目录>` | Steam 创意工坊内容目录 |

常用位置：

- 本地模组：`<游戏目录>/mods`
- Mod Loader 日志：`<游戏用户数据目录>/logs/modloader.log`
- Godot 日志：`<游戏用户数据目录>/logs/godot.log`
- 模组启用状态：`<游戏用户数据目录>/mod_user_profiles.json`
- 创意工坊物品：`<Steam创意工坊目录>/content/1637320/<物品ID>/`

## 重要提醒

- 稳定 `5.0.8.14` 仍然默认关闭模组加载，首页入口也默认隐藏。pck 补丁只负责让 Mod Loader 运行，入口还需要 `Fish-ShowModding`。
- 游戏更新和 Steam“验证文件完整性”会覆盖稳定分支的 `domekeeper.pck`，补丁需要重跑；staging 不需要这个补丁。
- 启用模组可能影响多人、成就和排行榜。稳定分支关闭模组入口的原因之一是多人模式稳定。
- 修改稳定分支的 pck 前先备份原始模组 zip 和 `domekeeper.pck`。
- 不要分发 `domekeeper.pck`、反编译工程或游戏原始资源。

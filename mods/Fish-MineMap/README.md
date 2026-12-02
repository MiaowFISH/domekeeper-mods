# Fish-MineMap

为 Dome Keeper `5.0.8.14` 稳定版和 `5.0.9.8` staging 提供右上角实时小地图和全屏地图。

## 目录

- `mods-unpacked/Fish-MineMap/`：正式模组源码。
- `dist/Fish-MineMap-1.0.0.zip`：安装包。
- `tests/Fish-MineMapTest/`：headless 集成测试脚手架。
- `tests/probes/Probe-MapUI/`：读取游戏内部地图 UI 的临时探针。
- `tests/staging-run-backup/`：本轮 staging 回归测试前的用户数据备份。
- `tests/state-backup/`：测试前的游戏状态备份。
- `evidence/logs/`：headless 验收日志。

## 构建

在 `<工作区>` 根目录运行：

```powershell
Compress-Archive `
  -LiteralPath 'mods/Fish-MineMap/mods-unpacked' `
  -DestinationPath 'mods/Fish-MineMap/dist/Fish-MineMap-1.0.0.zip' `
  -Force
```

zip 根目录必须直接包含 `mods-unpacked/Fish-MineMap/`。

## 使用

安装说明和操作方式见 [模组 README](mods-unpacked/Fish-MineMap/README.md)。

实现细节、headless 命令、断言内容和环境恢复方法见 [05-minemap.md](../../docs/05-minemap.md)。

测试模组会跳过开场并自动退出游戏，不能放进正式安装包。

## 回归测试

新游戏路径：

```powershell
Start-Process `
  -FilePath '<游戏目录>\domekeeper.exe' `
  -ArgumentList '--headless','--','--new-game' `
  -WorkingDirectory '<游戏目录>' `
  -RedirectStandardOutput '<工作区>\mods\Fish-MineMap\evidence\logs\newgame-stdout.log' `
  -RedirectStandardError '<工作区>\mods\Fish-MineMap\evidence\logs\newgame-stderr.log' `
  -PassThru `
  -WindowStyle Hidden
```

日志里应出现 `overlay attached` 和 `[MineMapTest] RESULT PASS`。读档路径去掉 `--new-game`，但需要有效的单人 autosave。

# 模组项目

本目录只放自有模组项目。每个项目包含可打包源码、构建产物、测试和验证证据。

- `Fish-MineMap/`：实时小地图与全屏地图。
- `Fish-ShowModding/`：恢复稳定 `5.0.8.14` 首页模组入口；staging 默认不需要。

项目内部约定：

- `mods-unpacked/` 保存符合 Mod Loader zip 结构的源码。
- `dist/` 保存可安装的 zip。
- `tests/` 保存集成测试、探针和测试状态备份。
- `evidence/` 保存验收日志和验证记录。

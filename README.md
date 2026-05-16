# 运动修仙 App

运动修仙是一款 Flutter App，将运动健身与修仙成长体系结合。用户通过跑步、骑行、跳绳、力量训练等真实运动获得灵力，灵力积累后推动境界突破。

## 当前状态
- 已实现四栏导航：仙途、功法、修为、仙府。
- 已实现核心修仙数值：9 大境界、4 阶段、每日上限、边际递减、心魔劫反作弊、连续修炼加成。
- 已实现双主题：日常模式与修炼模式。
- 修为 Tab 已展示境界详情与速查表；仙府 Tab 已提供主题偏好、身体参数、本地数据和管理入口。

## 文档入口
- [任务书](docs/task-book.md)：项目目标、阶段路线、验收标准。
- [开发需求](docs/requirements.md)：核心功能和数值设定。
- [技术规范](docs/technical-specs.md)：架构边界、不可改规则、验收命令。
- [设计规范](docs/design-specs.md)：主题色值、字体层级、间距、动效。
- [测试策略](docs/testing-strategy.md)：当前测试分层和最小基线。
- [开发工作流](docs/development-workflow.md)：每次开发的日志与验收流程。
- [开发日志](devlog/)：每日完成事项、待办、风险问题。

## 常用命令
```powershell
# 推荐镜像：清华镜像可能缺 Android debug engine artifacts
$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"

# 静态分析
flutter analyze

# 测试
flutter test

# 构建 APK
flutter build apk --release
```

## 已知环境注意事项
- 本机 `FLUTTER_STORAGE_BASE_URL` 环境变量指向清华镜像，部分 Android debug artifacts 缺失。每次执行 `flutter` 命令前需先 `export FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"` 覆盖。
- 如果 `flutter` 命令卡住，先检查 Flutter SDK 目录权限、Git `safe.directory` 和 `bin/cache` 锁文件。
- 在受限用户或沙箱中，可先使用 `dart --suppress-analytics analyze` 验证 Dart analyzer 基线。

## 下一阶段
阶段 5 将开始运动统计，基于现有 `ExerciseRecord` 做历史趋势、分类汇总和近期运动分布。

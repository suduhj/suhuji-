# 运动修仙 App — 测试策略

## 目标
测试策略优先保障数值稳定、数据不丢失、核心页面可打开。项目仍处于早期阶段，测试要小步补齐，不为了覆盖率做大范围重构。

## 当前基线
- 静态分析：`flutter analyze`
- Widget 冒烟测试：`flutter test`
- 受限环境 fallback：`dart --suppress-analytics analyze`

## 分层策略
- 模型单元测试：优先覆盖 `CultivationSystem`、`ExerciseCalculator`、`AntiCheatValidator` 和 `formatEnergy`。
- Widget 冒烟测试：验证 `XiuxianApp` 能启动，主标题、四栏导航和主题切换入口可见。
- 手工验收：验证运动录入、突破动画、管理面板、数据持久化和双主题显示。

## 最小测试清单
- `flutter analyze` 无 error / warning；info 级 lint 应尽量清零。
- `flutter test` 至少通过现有 widget 冒烟测试。
- 如果 Flutter 工具因 SDK 权限或镜像缺失无法运行，必须记录具体命令、错误、原因判断和 fallback 结果。

## 后续优先补测
- 境界阈值：练气 1000，后续境界 4 倍增长，阶段阈值 10% / 30% / 60% / 100%。
- 边际递减：0-1500、1501-2500、2501-3000、3000+ 四档。
- 心魔劫：异常距离、配速、频次、组数、负重、持续时间触发处罚。
- 连续修炼：7 天、30 天、100 天加成与中断重置。
- 存储兼容：旧 JSON 缺字段时能用默认值恢复。

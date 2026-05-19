# 运动修仙 App — 技术规范

## Agent 工作入口
- 先读 `CLAUDE.md`，再读 `docs/task-book.md`、本文件、`docs/design-specs.md`、`docs/testing-strategy.md` 和 `docs/development-workflow.md`。
- 每次开发前创建或更新 `devlog/YYYY-MM-DD.md`。
- 当前阶段只做任务书允许的改动；不在功能阶段顺手重构无关文件。
- 修改后必须记录验收结果；命令无法执行时，要把原因写入当天日志。

## 技术栈
- Flutter SDK: `^3.10.7`
- 语言: Dart
- 状态管理: `ValueNotifier`（主题切换）+ 本地 `StatefulWidget`
- 持久化: 自定义 `LocalStorage`（`dart:io` JSON 文件）
- 图标: `flutter_launcher_icons ^0.14.3`
- 优先平台: Android APK

## 架构边界
```
lib/
├── main.dart                     # 入口，ThemeMode 监听，RouteObserver
├── theme/
│   ├── app_theme.dart            # 双主题 ThemeData（light/dark）
│   └── theme_provider.dart       # ValueNotifier<ThemeMode>
├── models/
│   ├── cultivation.dart          # Realm/Stage 枚举 + realmColor()
│   ├── cultivation_config.dart   # 境界配置、上限、阈值、反作弊参数
│   ├── cultivation_system.dart   # 境界、连续修炼、每日上限、历史记录
│   └── exercise_config.dart      # 运动定义、输入、计算器、AntiCheatValidator
├── screens/
│   ├── home_screen.dart          # 四 Tab 主页面，当前主要业务入口
│   ├── exercise_screen.dart      # 备用运动选择页，功能已迁入功法 Tab
│   ├── breakthrough_screen.dart  # 升境突破动画
│   └── admin_screen.dart         # 管理面板
├── widgets/
│   ├── base_card.dart            # 基础卡片
│   ├── primary_button.dart       # 主按钮
│   ├── accent_button.dart        # 强调按钮
│   ├── progress_ring.dart        # 环形进度条
│   └── bottom_tab_bar.dart       # 四栏底部导航
└── utils/
    └── local_storage.dart        # 本地 JSON 存储
```

## 核心数据模型
- `CultivationSystem`: 管理 `totalSpiritEnergy`、`todaySpiritEnergy`、`lastExerciseDate`、`bodyWeight`、`history`、`consecutiveDays`、`streakBonus`。
- `RealmInfo`: 当前境界快照，包含境界、阶段、进度、距下一阶段/境界灵力、每日上限。
- `ExerciseDefinition`: 静态运动定义，包含名称、类别、图标、基础灵力、单位和标准配速/频次。
- `ExerciseInput`: 单次运动输入。
- `ExerciseRecord`: 运动历史记录，包含运动名、基础灵力、实际灵力、摘要和时间戳。

## 不可改规则
- 境界系统：9 大境界，练气基础配额 1000，下一境界配额为上一境界 4 倍。
- 阶段阈值：前期 0-10%，中期 10-30%，后期 30-60%，圆满 60-100%。
- 运动算法保持四类：有氧竞速、高频爆发、力量抗阻、静力耐力。
- 边际递减：`0-1500 = 1.0`，`1501-2500 = 0.7`，`2501-3000 = 0.5`，`3000+ = 0.0`。
- 心魔劫处罚：不合理参数触发，扣除 10 灵力。
- 突破动画只在 `newInfo.realmIndex > oldInfo.realmIndex` 时触发，降境不播放。
- 管理面板密码保持 `12123`，除非任务书明确要求修改。

## UI 与主题规则
- 颜色优先使用 `Theme.of(context).colorScheme.*`，设计色值见 `docs/design-specs.md`。
- 卡片优先使用 `BaseCard`；主按钮使用 `PrimaryButton`；强调按钮使用 `AccentButton`。
- 圆角统一 `BorderRadius.circular(16)`；间距使用 4、8、16、24。
- 禁止 `const` 与 `Theme.of(context)` 混用。
- 禁止嵌套 `GestureDetector` 造成 `RawGestureDetector` 冲突。
- 禁止 `IndexedStack` 包裹 `SingleChildScrollView`；Tab 当前使用条件渲染。
- 禁止 `SizedBox` 使用负值高度。

## 存储约定
- App 数据使用 `LocalStorage` 保存 JSON 字符串，当前 key 为 `cultivation_data`。
- 修改字段时必须兼容旧数据：`fromJson` 使用默认值，不能让旧用户数据解析崩溃。
- 历史记录最多保留 100 条，除非任务书明确要求改变。
- 数据迁移或清理逻辑必须写入当天日志，并补充手工验收步骤。

## 验收命令
```powershell
# 国内镜像（清华镜像缺 debug 引擎时，覆盖环境变量）
$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"

# 静态分析
flutter analyze

# 测试
flutter test

# 受限环境 fallback（不能替代 Flutter analyze，但可先看 Dart analyzer 结果）
dart --suppress-analytics analyze

# 模拟器运行
flutter run -d emulator-5554

# 构建 APK
flutter build apk --release
```

## 阶段验收要求
- 文档阶段：验证链接存在、日志栏目完整、没有误改 Dart 代码。
- 稳定性阶段：必须定位 `flutter analyze` 超时原因，并记录稳定可复现的验收命令。
- 功能阶段：至少运行 `flutter analyze`；核心数值功能还需要补单元测试或写清手工验收数据。
- UI 阶段：同时检查日常模式和修炼模式，避免文字溢出、主题硬编码和布局遮挡。

## 阶段 5：运动统计（2026-05-17）

### 目标
基于现有 `CultivationSystem.history`（`List<ExerciseRecord>`）在仙府 Tab 新增运动统计卡片，展示分类汇总和历史趋势。

### 新增文件
- `lib/utils/exercise_stats.dart` — 纯计算 utility，从 `List<ExerciseRecord>` 生成统计数据

### 修改文件
- `lib/screens/home_screen.dart` — 仙府 Tab 中插入统计卡片

### 不可改规则
- 不改 `ExerciseCalculator`、`CultivationConfig`、边际递减公式
- 不改 `ExerciseRecord` 字段
- 不新增外部依赖或云同步
- 统计仅基于现有 `history` 数据，最多 100 条记录

### UI 规格
- 卡片标题区 + 分类汇总行（有氧/爆发/力量/耐力）
- 近期 7 天灵力趋势（简略柱状或列表）
- 空数据状态友好提示
- 遵循设计规范：BaseCard、统一圆角 16、间距 4/8/16/24

### 验收
- `flutter analyze` 零错误
- 模拟器仙府 Tab 统计卡片正常显示
- 空数据状态可用

## 已知风险
- `flutter analyze` 曾在 120 秒内未返回；阶段 2 诊断为 SDK cache 权限/锁文件与 Git `safe.directory` 问题叠加导致，提权并临时配置 safe.directory 后可运行。
- 本机 `FLUTTER_STORAGE_BASE_URL` 环境变量指向清华镜像（`https://mirrors.tuna.tsinghua.edu.cn/flutter`），缺少部分 Android debug artifacts。当前通过每次执行 Flutter 命令前 `export FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"` 覆盖解决。
- `HomeScreen` 当前承载多个 Tab 与运动输入状态，后续开发要小步拆分或局部增强，避免一次性大重构。
- Android Gradle 依赖可能受网络影响，必要时使用项目既有 Maven 镜像配置。

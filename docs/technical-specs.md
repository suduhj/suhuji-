# 运动修仙 App — 技术规范

## 技术栈
- Flutter SDK: ^3.10.7
- 语言: Dart
- 状态管理: ValueNotifier（主题切换）+ 本地 StatefulWidget
- 持久化: 自定义 LocalStorage（dart:io JSON 文件）
- 图标: flutter_launcher_icons ^0.14.3

## 项目结构
```
lib/
├── main.dart                     # 入口，AnimatedTheme + RouteObserver
├── theme/
│   ├── app_theme.dart            # 双主题 ThemeData（light/dark）
│   └── theme_provider.dart       # ValueNotifier<ThemeMode>
├── models/
│   ├── cultivation.dart          # Realm/Stage 枚举 + realmColor()
│   ├── cultivation_config.dart   # 境界配置（配额/上限/反作弊参数）
│   ├── cultivation_system.dart   # CultivationSystem 核心逻辑
│   └── exercise_config.dart      # 运动定义/计算器/AntiCheatValidator
├── screens/
│   ├── home_screen.dart          # 主页面（四Tab）
│   ├── exercise_screen.dart      # 运动选择页面（备用，功能已迁入功法Tab）
│   ├── breakthrough_screen.dart  # 渡劫突破动画
│   └── admin_screen.dart         # 管理面板
├── widgets/
│   ├── base_card.dart            # 基础卡片（深色毛玻璃/浅色纯平）
│   ├── primary_button.dart       # 主按钮
│   ├── accent_button.dart        # 强调按钮
│   ├── progress_ring.dart        # 环形进度条（CustomPainter）
│   └── bottom_tab_bar.dart       # 底部四栏导航
└── utils/
    └── local_storage.dart        # 本地 JSON 文件存储
```

## 构建命令
```powershell
# 镜像源（必需，清华镜像缺 debug 引擎文件）
$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"

# 分析
flutter analyze

# 运行（模拟器）
flutter run -d emulator-5554

# 构建 APK
flutter build apk --release
```

## 已知问题与约定
1. 清华镜像（mirrors.tuna.tsinghua.edu.cn）缺 Flutter 引擎 debug 文件，必须用 storage.flutter-io.cn
2. Android Gradle 需在 build.gradle.kts/settings.gradle.kts 配置阿里云 Maven 镜像
3. 禁止使用 `const` + `Theme.of(context)`（运行时值）
4. 单层 GestureDetector，不嵌套（避免 RawGestureDetector 断言错误）
5. Tab 切换用条件渲染，不用 IndexedStack（SingleChildScrollView 溢出）

## 数据模型
- CultivationSystem: 管理 totalSpiritEnergy、todaySpiritEnergy、streak、history
- ExerciseRecord: 运动记录（exerciseName、baseEnergy、actualEnergy、summary、timestamp）
- RealmInfo: 境界信息快照（realmIndex、stageIndex、进度、所需灵力等）

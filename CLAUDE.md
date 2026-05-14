# 运动修仙 App — CLAUDE.md 项目指引

## 项目简介
运动修仙是一款将运动健身与修仙体系结合的 Flutter App。每次运动增加灵力值，灵力积累突破修为境界。支持 Android APK。

## 文档索引

| 文档 | 路径 | 说明 |
|------|------|------|
| 开发需求 | [docs/requirements.md](docs/requirements.md) | 核心功能、境界系统、运动算法、防崩坏机制 |
| 技术规范 | [docs/technical-specs.md](docs/technical-specs.md) | 技术栈、项目结构、构建命令、数据模型 |
| 设计规范 | [docs/design-specs.md](docs/design-specs.md) | 双主题色值、字体层级、圆角间距、动效规范 |
| 改进记录 | [docs/changelog.md](docs/changelog.md) | 全部版本改进历史 |
| 开发日志 | [devlog/](devlog/) | 每日开发记录与待办 |
| 备份代码 | [lib_backup/](lib_backup/) | 主题重构前的原始代码 |

## 工作约定

### 构建命令
```powershell
# 国内镜像（必需！清华镜像缺 debug 引擎）
$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"

# 分析代码
flutter analyze

# 模拟器运行
flutter run -d emulator-5554

# 构建 APK
flutter build apk --release
```

### 代码规范
1. **颜色**：必须使用 `Theme.of(context).colorScheme.*`，禁止硬编码色值
2. **卡片**：必须使用 `BaseCard` widget，不要手写 Card
3. **按钮**：主按钮用 `PrimaryButton`，强调用 `AccentButton`
4. **圆角**：统一 `BorderRadius.circular(16)`
5. **间距**：统一使用 4, 8, 16, 24 像素
6. **禁止**：`const` + `Theme.of(context)` 混用（运行时错误）
7. **禁止**：嵌套 GestureDetector（RawGestureDetector 冲突）
8. **禁止**：`SizedBox` 负值高度
9. **禁止**：IndexedStack 包裹 SingleChildScrollView（溢出）

### 关键约束
- 境界系统：4倍指数增长，练气 = 1000，公式不可改
- 运动算法：有氧/爆发/力量/耐力四种，公式不可改
- 边际递减：0-1500(1.0)、1501-2500(0.7)、2501-3000(0.5)、3000+(0.0)
- 设计色值：严格遵循 docs/design-specs.md 中的精确色值
- 突破动画：仅升境触发（realmIndex 增加），降境不播
- 管理面板：密码 12123
- 双主题：日常模式(浅) / 修炼模式(深)，通过 ThemeProvider 切换

### 修改前必读
1. 先看 [docs/design-specs.md](docs/design-specs.md) 了解色值与布局规范
2. 先看 [docs/technical-specs.md](docs/technical-specs.md) 了解项目结构
3. 改动后运行 `flutter analyze` 确保零错误
4. 改动后在实际设备/模拟器上验证

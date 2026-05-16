# 运动修仙 App — CLAUDE.md 项目指引

## 项目简介
运动修仙是一款将运动健身与修仙体系结合的 Flutter App。每次运动增加灵力值，灵力积累突破修为境界。支持 Android APK。

## 文档索引

| 文档 | 路径 | 说明 |
|------|------|------|
| 开发需求 | [docs/requirements.md](docs/requirements.md) | 核心功能、境界系统、运动算法、防崩坏机制 |
| 任务书 | [docs/task-book.md](docs/task-book.md) | 项目目标、当前状态、阶段路线、验收标准、下一批待办 |
| 技术规范 | [docs/technical-specs.md](docs/technical-specs.md) | Agent 执行规范、架构边界、不可改公式、存储约定、验收命令 |
| 设计规范 | [docs/design-specs.md](docs/design-specs.md) | 双主题色值、字体层级、圆角间距、动效规范 |
| 测试策略 | [docs/testing-strategy.md](docs/testing-strategy.md) | 测试分层、最小验收基线、后续补测范围 |
| 开发工作流 | [docs/development-workflow.md](docs/development-workflow.md) | 每次开发前中后步骤、日志规则、阶段验收方式 |
| 改进记录 | [docs/changelog.md](docs/changelog.md) | 全部版本改进历史 |
| 开发日志 | [devlog/](devlog/) | 每日开发记录与待办 |
| 日志模板 | [devlog/TEMPLATE.md](devlog/TEMPLATE.md) | 新建每日开发日志时使用 |
| 备份代码 | [lib_backup/](lib_backup/) | 主题重构前的原始代码 |

## 工作约定

### 执行原则
- 规划步骤，小步推进，不一口气做太多，确保项目稳定、安全、有效迭代
- 每阶段独立检验验收，验收不通过不进入下一阶段

### 需求转化流程：用户需求 → 任务书 → 技术规范
1. 收到用户需求后，先转化为**任务书**（更新 [docs/task-book.md](docs/task-book.md)）—— 给人看：明确目标、阶段划分、验收标准
2. 再将任务书细化为**技术规范**（更新 [docs/technical-specs.md](docs/technical-specs.md)）—— 给 Agent 看：架构边界、不可改规则、执行约束
3. 分阶段、分点执行，每阶段按验收标准检验
4. 验收结果记录到当日 `devlog/` 日志

### 工作顺序
1. 先读本文件，确认文档入口和关键约束
2. 再读 [docs/task-book.md](docs/task-book.md)，确认当前阶段目标和验收标准
3. 再读 [docs/technical-specs.md](docs/technical-specs.md)、[docs/design-specs.md](docs/design-specs.md) 与 [docs/testing-strategy.md](docs/testing-strategy.md)
4. 按 [docs/development-workflow.md](docs/development-workflow.md) 创建或更新当天日志
5. 小步开发，完成后记录验收结果和后续待办

### 每日日志规则
- 每次开发都要创建或更新 `devlog/YYYY-MM-DD.md`
- 模板使用 [devlog/TEMPLATE.md](devlog/TEMPLATE.md)
- 日志必须包含：今日目标、已完成、验收结果、待办事项、风险问题
- “已完成”只写已经落地的事项；无法完成的内容写入“待办事项”或“风险问题”

### 阶段验收规则
- 每个阶段必须按 [docs/task-book.md](docs/task-book.md) 的当前阶段验收标准收尾
- 文档阶段要确认链接存在、日志栏目完整、没有误改 Dart 代码
- 功能阶段至少运行 `flutter analyze`，核心数值改动还要补测试或手工验收数据
- 如果验收命令失败或超时，不能忽略，必须写入当天日志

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

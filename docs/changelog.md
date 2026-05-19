# 项目改进记录

## v1.0 → v1.35 完整改进历程

### 第一阶段：核心修仙系统（v1.0 — 2026-05-12）
- 从硬编码的单页面"打坐修炼"改为完整运动修仙系统
- 实现 9大境界 × 4阶段，4倍指数增长定律
- 实现四类运动灵力结算算法（有氧竞速/高频爆发/力量抗阻/静力耐力）
- 实现超额累进递减机制（阶梯递减，类似个税算法）
- 每日灵力上限 + 跨天自动重置
- 心魔劫反作弊合理性验证
- 道心通明连续打卡奖励（7/30/100天）
- 渡劫突破动画（闪电、屏幕震动、粒子效果）
- 管理面板（数据编辑、快捷操作、境界速查表）
- 密码保护（12123）

### 第二阶段：Bug 修复轮次（v1.0 — 2026-05-12）
- 修复 shared_preferences_android Pigeon 编译错误 → 改用纯 dart:io LocalStorage
- 修复清华镜像缺 Flutter Web SDK → flutter config --no-enable-web
- 修复跑步灵力数值爆炸 → 配速/频次钳制
- 修复每日上限不一致 → 动态读取境界名+上限
- 修复已达上限仍获灵力 → 双重保险拦截
- 修复境界进度计算错误
- 修复 RenderFlex 溢出（运动芯片）
- 修复 LocalStorage Android 只读文件系统崩溃 → 回退到系统临时目录
- 修复管理面板 PopScope 无限递归
- 修复 ModalRoute null 断言红屏
- 修复"开始修炼"无反应 → 运动功能移入功法阁 Tab
- 修复管理面板红屏 → 从备份恢复+主题适配
- 修复 GestureDetector 嵌套冲突 → 移除 _ScaleTap
- 修复 IndexedStack 99350px 溢出 → 恢复条件渲染
- 修复 TextEditingController 生命周期错误
- 修复境界掉落误播雷劫 → 仅升境触发

### 第三阶段：UI 主题重构（v1.20 — 2026-05-13）
- 引入双主题系统：日常模式(浅色) + 修炼模式(深色)
- 创建 AppTheme 静态类管理所有色值
- ValueNotifier 驱动的 ThemeMode 热切换
- AnimatedTheme 300ms 平滑过渡
- 可复用组件库：BaseCard（毛玻璃/纯平）、PrimaryButton（外发光）、AccentButton、ProgressRing（CustomPainter）、BottomTabBar
- 严格遵循设计规范：精确色值、统一圆角16px、字体层级、间距规范
- 所有屏幕改为 Theme.of(context) 响应式配色

### 第四阶段：构建与部署（v1.30 — 2026-05-13）
- 修复 Android Gradle Maven 镜像（阿里云）
- 修复 Gradle Wrapper 下载被墙（腾讯云镜像手动下载）
- 自定义 App 图标（flutter_launcher_icons）
- App 名称改为"运动修仙"
- 生成 release APK 多版本迭代

### 第五阶段：项目规范化（v1.35 — 2026-05-14）
- 创建 docs/ 文档中心（需求/技术/设计规范）
- 创建 devlog/ 开发日志
- 创建 CLAUDE.md 项目指引
- 原始代码备份 lib_backup/

### 第六阶段：规范与修为页完善（2026-05-16）
- 增强文档体系：任务书、开发工作流、测试策略、每日开发日志模板
- 排查 `flutter analyze` 超时，确认主要由 SDK cache 权限/锁文件与 Git safe.directory 问题导致
- 记录清华镜像风险：本机 Flutter cache 缺 Android debug artifacts，debug 运行前需切换到 storage.flutter-io.cn 并补齐 cache
- 将 README 从 Flutter 默认模板改为项目说明
- 修复 analyzer info 级 lint，`flutter analyze --no-pub` 清零
- 完善“修为”Tab：当前境界概览、阶段进度、突破所需灵力、境界速查表
- 新增修为 Tab widget 冒烟测试

### 第七阶段：仙府页完善（2026-05-16）
- 完善”仙府”Tab：主题偏好、身体参数、本地数据摘要、管理面板入口
- 主题偏好写入本地存储，App 启动后恢复上次选择
- 体重参数写入 `CultivationSystem.bodyWeight` 并持久化，但不接入运动灵力公式
- 为 HomeScreen 的 TextEditingController 补充 dispose
- 新增仙府 Tab widget 冒烟测试

### v1.3.8 — Bug 修复与文档规范统一（2026-05-17）
**Bug 修复**
- 修复体重对话框 TextEditingController 提前释放导致红屏
- 修复管理面板 dispose 时调用 setState 导致框架断言失败
- 修复主题恢复在 initState 中触发 build 阶段 rebuild

**文档规范**
- CLAUDE.md 新增”执行原则”和”需求转化流程”：用户需求 → 任务书 → 技术规范 → 分阶段验收
- 全部规范文档统一验收命令为标准 `flutter analyze` / `flutter test`（去掉 `--no-pub`）
- 更新镜像问题描述为”有稳定 workaround”，从待办移除
- 测试策略移除阶段 2 引用，改为通用最小测试清单
- README 命令和环境说明同步更新

### 阶段 5：运动统计（2026-05-17）
- 新增 `lib/utils/exercise_stats.dart` 运动统计计算 utility
- 仙府 Tab 新增"运动统计"卡片：四类运动汇总（有氧/爆发/力量/耐力）
- 近 7 天灵力趋势柱状图
- 热门运动项目排行
- 空数据状态友好提示

# 运动修仙 App — 设计规范

## 全局通用规范
- 统一圆角：`BorderRadius.circular(16)`（所有卡片和容器）
- 统一分割线：1px 实线（`Divider` 或 `BorderSide`），颜色跟随主题
- 统一间距：padding/margin 使用 4, 8, 16, 24 像素规范
- 绝对禁止：高饱和颜色、Image.asset 背景图、尖锐直角布局、厚重纯色边框

## 字体层级
| 用途 | 字体 | fontWeight |
|------|------|------------|
| 大标题/境界名 | 思源宋体 (Source Han Serif SC) | bold |
| 正文 | 思源黑体 (Source Han Sans SC) | normal |
| 数据数字 | Roboto Mono (等宽英文) | bold |

## 日常模式（Light Mode）
```
主色 Primary:     #62B6CB  青岚浅青蓝
背景 Background:  #F8FAFC  流云白
强调 Accent:      #E57C4A  朱砂橘
主文本 Text:      #333842  墨灰
卡片 Card:        #FFFFFF
边框 Border:      #E2E8F0  浅竹灰
```
- 页面背景：Container + LinearGradient 淡水墨渐变
- 卡片：纯平设计 + BoxShadow（black12, blur 8px）
- 主按钮：8px 阴影 + 2px 偏移

## 修炼模式（Dark Mode）
```
主色 Primary:     #00C896  暗翡翠绿
背景 Background:  #1E293B  深青灰
强调 Accent:      #FFB700  琉璃金
主文本 Text:      #F8FAFC
卡片 Card:        white 0.15 opacity
边框 Border:      white 0.1 opacity
```
- 卡片：ClipRRect + BackdropFilter（sigmaX:10, sigmaY:10）+ 0.5px 边框
- 按钮外发光：同色系 BoxShadow（blur 20px, spread 2px）
- 进度条发光：MaskFilter.blur（8px）

## 动效规范
- 主题切换：AnimatedTheme 300ms 平滑过渡
- 页面切换：CupertinoPageRoute 平滑滑动
- 卡片点击：HapticFeedback.lightImpact() 震动反馈
- 按钮点击：缩放至 0.95、150ms 回弹（轻量场景，无冲突时启用）

## 境界配色
| 境界 | 色值 | 色名 |
|------|------|------|
| 练气 | #90CAF9 | 浅蓝 |
| 筑基 | #66BB6A | 翠绿 |
| 金丹 | #FFD54F | 金色 |
| 元婴 | #FF8A65 | 赤橙 |
| 出窍 | #CE93D8 | 紫色 |
| 分神 | #80DEEA | 青色 |
| 合体 | #F48FB1 | 樱粉 |
| 渡劫 | #B39DDB | 深紫 |
| 大乘 | #FFD700 | 纯金 |

import 'package:flutter/material.dart';

/// 主题状态管理 — 基于 ValueNotifier 的轻量级主题切换
class ThemeProvider extends ValueNotifier<ThemeMode> {
  ThemeProvider() : super(ThemeMode.dark); // 默认修炼模式（深色）

  bool get isDark => value == ThemeMode.dark;
  bool get isLight => value == ThemeMode.light;

  /// 切换主题模式
  void toggle() {
    value = isDark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  /// 日常模式
  void setLight() {
    value = ThemeMode.light;
    notifyListeners();
  }

  /// 修炼模式
  void setDark() {
    value = ThemeMode.dark;
    notifyListeners();
  }
}

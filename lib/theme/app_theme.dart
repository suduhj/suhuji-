import 'package:flutter/material.dart';

/// 全局主题静态类 —— 统一管理双主题所有色值与样式
class AppTheme {
  AppTheme._();

  // ======== 日常模式（Light）精确色值 ========
  static const _lightPrimary = Color(0xFF62B6CB);
  static const _lightBackground = Color(0xFFF8FAFC);
  static const _lightAccent = Color(0xFFE57C4A);
  static const _lightTextPrimary = Color(0xFF333842);
  static const _lightCard = Color(0xFFFFFFFF);
  static const _lightBorder = Color(0xFFE2E8F0);

  // ======== 修炼模式（Dark）精确色值 ========
  static const _darkPrimary = Color(0xFF00C896);
  static const _darkBackground = Color(0xFF1E293B);
  static const _darkAccent = Color(0xFFFFB700);
  static const _darkTextPrimary = Color(0xFFF8FAFC);
  static const _darkCardBg = Color(0xFF1E293B);
  static const _darkBorder = Color(0x19FFFFFF); // white 0.1

  // ======== Light ThemeData ========
  static ThemeData get lightTheme => ThemeData(
        brightness: Brightness.light,
        useMaterial3: true,
        colorScheme: const ColorScheme.light(
          primary: _lightPrimary,
          onPrimary: Color(0xFFFFFFFF),
          secondary: _lightAccent,
          surface: _lightCard,
          surfaceContainerLow: _lightCard,
          surfaceContainerHighest: Color(0xFFF1F5F9),
          onSurface: _lightTextPrimary,
          outline: _lightBorder,
          outlineVariant: Color(0xFFCBD5E1),
        ),
        scaffoldBackgroundColor: _lightBackground,
        cardTheme: const CardThemeData(
          color: _lightCard,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        dividerTheme: const DividerThemeData(
          color: _lightBorder,
          thickness: 1,
          space: 1,
        ),
        textTheme: _buildTextTheme(_lightTextPrimary),
        appBarTheme: const AppBarTheme(
          backgroundColor: _lightBackground,
          foregroundColor: _lightTextPrimary,
          elevation: 0,
        ),
      );

  // ======== Dark ThemeData ========
  static ThemeData get darkTheme => ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        colorScheme: const ColorScheme.dark(
          primary: _darkPrimary,
          onPrimary: Color(0xFF1E293B),
          secondary: _darkAccent,
          surface: _darkCardBg,
          surfaceContainerLow: Color(0xFF293548),
          surfaceContainerHighest: Color(0xFF334155),
          onSurface: _darkTextPrimary,
          outline: _darkBorder,
          outlineVariant: Color(0x33FFFFFF),
        ),
        scaffoldBackgroundColor: _darkBackground,
        cardTheme: CardThemeData(
          color: Colors.white.withValues(alpha: 0.15),
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        dividerTheme: const DividerThemeData(
          color: _darkBorder,
          thickness: 1,
          space: 1,
        ),
        textTheme: _buildTextTheme(_darkTextPrimary),
        appBarTheme: const AppBarTheme(
          backgroundColor: _darkBackground,
          foregroundColor: _darkTextPrimary,
          elevation: 0,
        ),
      );

  /// 统一字体层级：大标题衬线体 | 正文无衬线 | 数字等宽英文字体
  static TextTheme _buildTextTheme(Color textColor) {
    return TextTheme(
      // 大标题/境界名 — 思源宋体（衬线体）
      headlineLarge: TextStyle(
        fontFamily: 'Source Han Serif SC, Noto Serif SC, serif',
        fontWeight: FontWeight.bold,
        fontSize: 28,
        color: textColor,
        letterSpacing: 4,
      ),
      headlineMedium: TextStyle(
        fontFamily: 'Source Han Serif SC, Noto Serif SC, serif',
        fontWeight: FontWeight.bold,
        fontSize: 22,
        color: textColor,
      ),
      // 正文 — 思源黑体（无衬线）
      bodyLarge: TextStyle(
        fontFamily: 'Source Han Sans SC, Noto Sans SC, sans-serif',
        fontSize: 16,
        color: textColor,
      ),
      bodyMedium: TextStyle(
        fontFamily: 'Source Han Sans SC, Noto Sans SC, sans-serif',
        fontSize: 14,
        color: textColor,
      ),
      bodySmall: TextStyle(
        fontFamily: 'Source Han Sans SC, Noto Sans SC, sans-serif',
        fontSize: 12,
        color: textColor,
      ),
      // 数据数字 — Roboto Mono（等宽）
      labelLarge: TextStyle(
        fontFamily: 'Roboto Mono, monospace',
        fontWeight: FontWeight.bold,
        fontSize: 16,
        color: textColor,
      ),
      labelMedium: TextStyle(
        fontFamily: 'Roboto Mono, monospace',
        fontWeight: FontWeight.bold,
        fontSize: 13,
        color: textColor,
      ),
    );
  }
}

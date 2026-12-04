import 'package:flutter/material.dart';

class AppTheme {
  // 核心品牌色板：汽车工业设计风（高对比度，符合 WCAG AA 标准）
  static const Color primaryOrange = Color(0xFFFF5722); // 性能卡钳橙
  static const Color darkBackground = Color(0xFF0F1115); // 碳纤维深黑底色
  static const Color darkSurface = Color(0xFF181B22); // 仪表盘卡片底色
  static const Color darkSurfaceElevated = Color(0xFF222731); // 高亮模块底色

  static const Color lightBackground = Color(0xFFF4F6F9); // 展厅冷白底色
  static const Color lightSurface = Color(0xFFFFFFFF); // 纯白卡片底色

  // 深色主题（默认主打，展现工业设计质感）
  static ThemeData get darkTheme {
    final baseTextTheme = ThemeData.dark().textTheme;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: primaryOrange,
        onPrimary: Colors.white,
        secondary: Color(0xFF38BDF8), // 仪表盘冷蓝辅助色
        onSecondary: Color(0xFF08121E),
        surface: darkSurface,
        onSurface: Color(0xFFF1F5F9), // 高对比度主文字
        onSurfaceVariant: Color(0xFF94A3B8), // 次要标签文字
        error: Color(0xFFEF4444),
        onError: Colors.white,
        outline: Color(0xFF2E3543),
      ),
      scaffoldBackgroundColor: darkBackground,
      textTheme: baseTextTheme.copyWith(
        headlineMedium: const TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          color: Color(0xFFF8FAFC),
        ),
        titleLarge: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Color(0xFFF8FAFC),
        ),
        titleMedium: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Color(0xFFF1F5F9),
        ),
        bodyMedium: const TextStyle(
          fontSize: 14,
          height: 1.45,
          color: Color(0xFFCBD5E1),
        ),
        labelLarge: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: darkBackground,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF282E3B), width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkSurfaceElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2E3543)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2E3543)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryOrange, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryOrange,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  // 浅色主题（支持系统自动切换，展示完整 theming 能力）
  static ThemeData get lightTheme {
    final baseTextTheme = ThemeData.light().textTheme;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: primaryOrange,
        onPrimary: Colors.white,
        secondary: Color(0xFF0284C7),
        onSecondary: Colors.white,
        surface: lightSurface,
        onSurface: Color(0xFF0F172A),
        onSurfaceVariant: Color(0xFF475569),
        error: Color(0xFFDC2626),
        onError: Colors.white,
        outline: Color(0xFFE2E8F0),
      ),
      scaffoldBackgroundColor: lightBackground,
      textTheme: baseTextTheme.copyWith(
        headlineMedium: const TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          color: Color(0xFF0F172A),
        ),
        titleLarge: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Color(0xFF0F172A),
        ),
      ),
      cardTheme: CardThemeData(
        color: lightSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';

const _fontFallback = ['NotoSansDevanagari', 'NotoSansThai'];

abstract final class AppPalette {
  static const primary = Color(0xFF3457C9);
  static const ink = Color(0xFF202D48);
  static const success = Color(0xFF26704A);
  static const paper = Color(0xFFFBF8F1);
  static const muted = Color(0xFF637087);
  static const line = Color(0xFFDCE1EB);
  static const soft = Color(0xFFEBEFFC);
  static const accent = Color(0xFF3457C9);
}

ThemeData appTheme() => ThemeData(
  useMaterial3: true,
  fontFamily: 'NotoSans',
  fontFamilyFallback: _fontFallback,
  scaffoldBackgroundColor: AppPalette.paper,
  colorScheme:
      ColorScheme.fromSeed(
        seedColor: AppPalette.primary,
        surface: AppPalette.paper,
      ).copyWith(
        primary: AppPalette.primary,
        onPrimary: Colors.white,
        primaryContainer: AppPalette.soft,
        onPrimaryContainer: AppPalette.primary,
        secondary: AppPalette.accent,
        onSurface: AppPalette.ink,
        surfaceTint: Colors.transparent,
      ),
  textTheme: const TextTheme(
    bodyMedium: TextStyle(
      fontFamily: 'NotoSans',
      fontFamilyFallback: _fontFallback,
      fontSize: 14,
      height: 1.55,
      color: AppPalette.ink,
    ),
    bodyLarge: TextStyle(
      fontFamily: 'NotoSans',
      fontFamilyFallback: _fontFallback,
      fontSize: 16,
      height: 1.6,
      color: AppPalette.ink,
    ),
    titleLarge: TextStyle(
      fontFamily: 'NotoSans',
      fontFamilyFallback: _fontFallback,
      fontSize: 22,
      fontWeight: FontWeight.w600,
      color: AppPalette.ink,
    ),
    titleMedium: TextStyle(
      fontFamily: 'NotoSans',
      fontFamilyFallback: _fontFallback,
      fontSize: 17,
      fontWeight: FontWeight.w600,
      color: AppPalette.ink,
    ),
  ),
  dividerTheme: const DividerThemeData(
    color: AppPalette.line,
    thickness: 1,
    space: 24,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: AppPalette.paper,
    foregroundColor: AppPalette.ink,
    centerTitle: false,
    scrolledUnderElevation: 0,
    elevation: 0,
    titleSpacing: 20,
    titleTextStyle: TextStyle(
      fontFamily: 'NotoSans',
      fontFamilyFallback: _fontFallback,
      fontSize: 19,
      fontWeight: FontWeight.w600,
      color: AppPalette.ink,
    ),
    shape: Border(bottom: BorderSide(color: AppPalette.line)),
  ),
  navigationBarTheme: NavigationBarThemeData(
    height: 72,
    backgroundColor: AppPalette.paper,
    elevation: 0,
    indicatorColor: AppPalette.soft,
    iconTheme: WidgetStateProperty.resolveWith(
      (states) => IconThemeData(
        color: states.contains(WidgetState.selected)
            ? AppPalette.primary
            : AppPalette.muted,
        size: 24,
      ),
    ),
    indicatorShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
    ),
    labelTextStyle: WidgetStateProperty.resolveWith(
      (states) => TextStyle(
        fontFamily: 'NotoSans',
        fontFamilyFallback: _fontFallback,
        fontSize: 11,
        fontWeight: states.contains(WidgetState.selected)
            ? FontWeight.w600
            : FontWeight.w400,
        color: states.contains(WidgetState.selected)
            ? AppPalette.primary
            : AppPalette.muted,
      ),
    ),
  ),
  cardTheme: CardThemeData(
    color: Colors.white,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: AppPalette.line),
      borderRadius: BorderRadius.circular(10),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: AppPalette.primary,
      foregroundColor: Colors.white,
      minimumSize: const Size(0, 48),
      textStyle: const TextStyle(
        fontFamily: 'NotoSans',
        fontFamilyFallback: _fontFallback,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: AppPalette.primary,
      minimumSize: const Size(0, 48),
      side: const BorderSide(color: AppPalette.line),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: AppPalette.primary,
      minimumSize: const Size(0, 44),
      textStyle: const TextStyle(
        fontFamily: 'NotoSans',
        fontFamilyFallback: _fontFallback,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    ),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: Colors.transparent,
    selectedColor: AppPalette.soft,
    side: const BorderSide(color: AppPalette.line),
    labelStyle: const TextStyle(
      fontFamily: 'NotoSans',
      fontFamilyFallback: _fontFallback,
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: AppPalette.ink,
    ),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    labelStyle: const TextStyle(
      fontFamily: 'NotoSans',
      fontFamilyFallback: _fontFallback,
      fontSize: 14,
      color: AppPalette.muted,
    ),
    hintStyle: const TextStyle(
      fontFamily: 'NotoSans',
      fontFamilyFallback: _fontFallback,
      fontSize: 13,
      color: AppPalette.muted,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AppPalette.line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AppPalette.primary, width: 2),
    ),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
  ),
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: AppPalette.primary,
    linearTrackColor: AppPalette.line,
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: AppPalette.ink,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  ),
  tooltipTheme: const TooltipThemeData(
    waitDuration: Duration(milliseconds: 450),
  ),
);

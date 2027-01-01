import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF2786B9);
  static const Color primaryDark = Color(0xFF176FA8);
  static const Color primaryLight = Color(0xFFEAF2FC);
  static const Color accent = Color(0xFFFFC928);
  static const Color grey = Color(0xFF8996A1);
  static const Color greyLight = Color(0xFFE7EBEF);
  static const Color greyDark = Color(0xFF788794);
  static const Color white = Color(0xFFFFFFFF);
  static const Color background = Color(0xFFF6F7FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color card = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF172B3A);
  static const Color textSecondary = Color(0xFF6C7B87);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color success = Color(0xFF20A56D);
  static const Color warning = Color(0xFFE89A32);
  static const Color error = Color(0xFFD94B58);
  static const Color info = Color(0xFF397FC1);
}

class AppTheme {
  static const String fontFamily = 'Vazirmatn';

  static ThemeData get lightTheme {
    final base = ThemeData.light(useMaterial3: true);
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: AppColors.textOnPrimary,
      secondary: const Color(0xFF27A9A0),
      onSecondary: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      error: AppColors.error,
      onError: Colors.white,
    );
    final appliedTextTheme = base.textTheme.apply(
      fontFamily: fontFamily,
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    );
    final textTheme = appliedTextTheme.copyWith(
      displayLarge: appliedTextTheme.displayLarge?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -.35, height: 1.25),
      displayMedium: appliedTextTheme.displayMedium?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -.3, height: 1.3),
      displaySmall: appliedTextTheme.displaySmall?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -.2, height: 1.35),
      headlineLarge: appliedTextTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w700, height: 1.35),
      headlineMedium: appliedTextTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.4),
      headlineSmall: appliedTextTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.4),
      titleLarge: appliedTextTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, height: 1.4),
      titleMedium: appliedTextTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600, height: 1.45),
      titleSmall: appliedTextTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600, height: 1.45),
      bodyLarge: appliedTextTheme.bodyLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w400, height: 1.7),
      bodyMedium: appliedTextTheme.bodyMedium?.copyWith(fontSize: 15, fontWeight: FontWeight.w400, height: 1.65),
      bodySmall: appliedTextTheme.bodySmall?.copyWith(fontSize: 13, fontWeight: FontWeight.w400, height: 1.55),
      labelLarge: appliedTextTheme.labelLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
      labelMedium: appliedTextTheme.labelMedium?.copyWith(fontSize: 13, fontWeight: FontWeight.w500),
      labelSmall: appliedTextTheme.labelSmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w500),
    );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.surface,
      textTheme: textTheme,
      primaryTextTheme: base.primaryTextTheme.apply(fontFamily: fontFamily),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 17,
          height: 1.4,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        iconTheme: IconThemeData(color: AppColors.textSecondary),
      ),
      cardTheme: CardTheme(
        color: AppColors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 1,
        shadowColor: const Color(0x14172B3A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFE8EDF1), width: .8),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 12,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFFE8EDF1), width: 1),
        ),
        titleTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: AppColors.textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: AppColors.textSecondary,
          fontSize: 13,
          height: 1.75,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF263B4B),
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: Colors.white,
          fontSize: 13,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        modalBackgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.grey,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        textStyle: const TextStyle(fontFamily: fontFamily, color: AppColors.textPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFE8EDF1)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFFE7EBEF)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFFE7EBEF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        labelStyle: const TextStyle(fontFamily: fontFamily, color: AppColors.textSecondary),
        hintStyle: const TextStyle(fontFamily: fontFamily, color: Color(0xFF9AA6B1)),
        prefixIconColor: AppColors.primary,
        suffixIconColor: AppColors.grey,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textOnPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontFamily: fontFamily, fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textOnPrimary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontFamily: fontFamily, fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: const Color(0xFFF1F5F7),
        selectedColor: AppColors.primaryLight,
        secondarySelectedColor: AppColors.primaryLight,
        labelStyle: const TextStyle(fontFamily: fontFamily, color: AppColors.textPrimary),
        side: const BorderSide(color: Color(0xFFE7EBEF)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.grey,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: TextStyle(fontFamily: fontFamily, fontSize: 11, fontWeight: FontWeight.w700),
        unselectedLabelStyle: TextStyle(fontFamily: fontFamily, fontSize: 10, fontWeight: FontWeight.w500),
        elevation: 8,
      ),
      navigationBarTheme: NavigationBarThemeData(
        labelTextStyle: MaterialStateProperty.resolveWith((states) => TextStyle(
          fontFamily: fontFamily,
          fontSize: 11,
          fontWeight: states.contains(MaterialState.selected) ? FontWeight.w700 : FontWeight.w500,
        )),
      ),
      tabBarTheme: const TabBarTheme(
        labelStyle: TextStyle(fontFamily: fontFamily, fontSize: 13, fontWeight: FontWeight.w700),
        unselectedLabelStyle: TextStyle(fontFamily: fontFamily, fontSize: 12, fontWeight: FontWeight.w500),
      ),
      dividerColor: const Color(0xFFE8EDF1),
      visualDensity: VisualDensity.adaptivePlatformDensity,
    );
  }
}

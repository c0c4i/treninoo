import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'colors/grey.dart';

Color kPrimaryColor = const Color(0xFFC4152B);
Color kAccentColor = const Color(0xFF006400);
Color kErrorColor = const Color(0xFFF03738);

Color kSuccessColor = const Color(0xFF4BB543);
Color kWarningColor = const Color(0xFFF3BB1C);
Color kGreyColor = const Color(0xFFC2C9D1);
Color kBlackColor = Colors.black;
Color kWhiteColor = Colors.white;

const double kRadius = 16.0;
const double kPadding = 12.0;
const double kPagePadding = 24.0;
const double kButtonPadding = 16.0;

class AppTheme {
  static isDarkMode(BuildContext context) {
    return Theme.of(context).colorScheme.brightness == Brightness.dark;
  }

  static ThemeData light = ThemeData(
    useMaterial3: false,
    colorScheme: ColorScheme(
      primary: kPrimaryColor,
      secondary: kPrimaryColor,
      surface: Colors.white,
      error: kErrorColor,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: Colors.black,
      onError: Colors.white,
      brightness: Brightness.light,
    ),
    fontFamily: "Cabin",
    extensions: [AppColors.light],
    inputDecorationTheme: InputDecorationTheme(
      fillColor: Grey.lightest1,
      filled: true,
      labelStyle: TextStyle(
        color: Grey.dark,
      ),
      border: OutlineInputBorder(
        borderSide: BorderSide(
          color: Grey.light,
          width: 1,
        ),
        borderRadius: const BorderRadius.all(Radius.circular(kRadius)),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(
          color: Grey.light,
          width: 1,
        ),
        borderRadius: const BorderRadius.all(Radius.circular(kRadius)),
      ),
      prefixStyle: TextStyle(
        color: kGreyColor.withValues(alpha: 0.75),
      ),
    ),
  );

  // Dark colours from the dark mode design; see AppColors.dark for the rest.
  static const _darkBackground = Color(0xFF111215);
  static const _darkSurface = Color(0xFF1B1D21);
  static const _darkText = Color(0xFFF3F4F6);

  static ThemeData dark = ThemeData(
    useMaterial3: false,
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark().copyWith(
      primary: kPrimaryColor,
      secondary: kPrimaryColor,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      surface: _darkSurface,
      onSurface: _darkText,
    ),
    scaffoldBackgroundColor: _darkBackground,
    canvasColor: _darkBackground,
    cardColor: _darkSurface,
    dividerColor: AppColors.dark.outlineSoft,
    fontFamily: "Cabin",
    extensions: [AppColors.dark],
    appBarTheme: const AppBarTheme(backgroundColor: _darkBackground),
    dialogTheme: const DialogThemeData(backgroundColor: _darkSurface),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: _darkSurface,
      modalBackgroundColor: _darkSurface,
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: const Color(0xFF17191C),
      selectedItemColor: AppColors.dark.brandText,
      unselectedItemColor: AppColors.dark.textMuted,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Color(0xFF30343B),
      foregroundColor: _darkText,
      shape: CircleBorder(side: BorderSide(color: Color(0xFF454A53))),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(_darkText),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? kPrimaryColor
            : AppColors.dark.track,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Colors.transparent
            : AppColors.dark.outline,
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: AppColors.dark.brandText,
    ),
    inputDecorationTheme: InputDecorationTheme(
      fillColor: _darkSurface,
      filled: true,
      labelStyle: TextStyle(color: AppColors.dark.textMuted),
      hintStyle: TextStyle(color: AppColors.dark.textMuted),
      border: OutlineInputBorder(
        borderSide: BorderSide(color: AppColors.dark.outline, width: 1),
        borderRadius: const BorderRadius.all(Radius.circular(kRadius)),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: AppColors.dark.outline, width: 1),
        borderRadius: const BorderRadius.all(Radius.circular(kRadius)),
      ),
      prefixStyle: TextStyle(color: AppColors.dark.textMuted),
    ),
  );
}

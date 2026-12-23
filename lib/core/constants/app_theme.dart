import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// White paper, near-black ink and one green for the thing to do next.
abstract class AppTheme {
  static const green = Color(0xFF0B5D4B);
  static const ink = Color(0xFF1A1A1A);
  static const grey = Color(0xFF5C5C5C);
  static const line = Color(0xFFDDDDDD);

  /// Behind photos while they load, or when there is none.
  static const blank = Color(0xFFF1F1EF);
  static const danger = Color(0xFFB3261E);

  static final _corners = RoundedRectangleBorder(borderRadius: BorderRadius.circular(6));
  static const _buttonText = TextStyle(fontFamily: 'Hind', fontSize: 18, fontWeight: FontWeight.w600);

  static final light = ThemeData(
    useMaterial3: true,
    fontFamily: 'Hind',
    scaffoldBackgroundColor: Colors.white,
    colorScheme: ColorScheme.fromSeed(seedColor: green).copyWith(
      primary: green,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: ink,
      onSurfaceVariant: grey,
      surfaceTint: Colors.transparent,
      surfaceContainer: Colors.white,
      surfaceContainerLow: Colors.white,
      surfaceContainerHigh: Colors.white,
      surfaceContainerHighest: blank,
      secondaryContainer: blank,
      onSecondaryContainer: ink,
      outline: const Color(0xFF8A8A8A),
      outlineVariant: line,
      error: danger,
    ),
    textTheme: const TextTheme(
      headlineSmall: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, height: 1.25),
      titleMedium: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, height: 1.3),
      bodyLarge: TextStyle(fontSize: 17, height: 1.4),
      bodyMedium: TextStyle(fontSize: 16, height: 1.4),
    ).apply(fontFamily: 'Hind', bodyColor: ink, displayColor: ink),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      titleTextStyle: TextStyle(fontFamily: 'Hind', fontSize: 22, fontWeight: FontWeight.w700, color: ink),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54), shape: _corners, textStyle: _buttonText),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: _corners,
        foregroundColor: ink,
        side: const BorderSide(color: Color(0xFF8A8A8A)),
        textStyle: _buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: _corners,
        textStyle: const TextStyle(fontFamily: 'Hind', fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
      errorStyle: const TextStyle(fontSize: 14, color: danger),
      errorMaxLines: 3,
      helperStyle: const TextStyle(fontSize: 14, color: grey),
      helperMaxLines: 3,
    ),
    dividerTheme: const DividerThemeData(color: line, thickness: 1, space: 1),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      elevation: 0,
      height: 68,
      indicatorColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(size: 26, color: s.contains(WidgetState.selected) ? green : grey)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontFamily: 'Hind',
            fontSize: 14,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w400,
            color: s.contains(WidgetState.selected) ? green : grey,
          )),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
    ),
    dialogTheme: DialogThemeData(backgroundColor: Colors.white, shape: _corners),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: ink,
      contentTextStyle: TextStyle(fontFamily: 'Hind', fontSize: 16, color: Colors.white),
      actionTextColor: Color(0xFF9BE3CF),
    ),
  );
}

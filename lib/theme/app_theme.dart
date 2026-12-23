import 'package:flutter/material.dart';

/// Nandin meat brand palette and the widget defaults derived from it.
///
/// Screens only ever reference these tokens — never raw hex values.
class AppTheme {
  const AppTheme._();

  // Brand. The logo keeps its own brighter red; these are the UI reds.
  static const Color brand = Color(0xFF7A0C0E);
  static const Color brandDark = Color(0xFF5A0709);
  static const Color brandTint = Color(0xFFF6EAE8);
  static const Color ringTrack = Color(0xFFF1DFDC);

  /// Thin decorative arc on [brandTint] (login backdrop); ringTrack is too
  /// pale to see there.
  static const Color ringSoft = Color(0xFFE9CBC7);

  /// Text and icons drawn on top of [brand].
  static const Color onBrand = Color(0xFFFFFFFF);

  // Status. Each colour is used for text/icons; *Tint is the panel behind it
  // and *OnTint is the text colour to use on that panel.
  static const Color success = Color(0xFF14693F);
  static const Color successTint = Color(0xFFE0EFE7);

  static const Color warning = Color(0xFF8A5200);
  static const Color warningTint = Color(0xFFFBE9CB);
  static const Color warningOnTint = Color(0xFF6B4300);

  /// Non-text warning marks (the anket ring when attendance is still locked).
  static const Color warningStrong = Color(0xFFC77700);

  static const Color danger = Color(0xFFC2320E);
  static const Color dangerTint = Color(0xFFFBE7DD);
  static const Color dangerOnTint = Color(0xFF7A2408);

  static const Color info = Color(0xFF2E6BB8);

  // Neutrals.
  static const Color surface = Color(0xFFFFFFFF);
  static const Color background = Color(0xFFF6F3F2);
  static const Color fill = Color(0xFFECE5E3);
  static const Color border = Color(0xFFE2DAD8);
  static const Color inputBorder = Color(0xFFCFC5C2);
  static const Color textPrimary = Color(0xFF1E1716);
  static const Color textMuted = Color(0xFF665B59);

  // Shape.
  /// Cards.
  static const double radius = 22;
  static const double radiusNotice = 18;
  static const double radiusButton = 18;
  static const double radiusInput = 14;

  // Layout.
  static const double gutter = 20;
  static const double buttonHeight = 58;
  static const double inputHeight = 54;

  /// Times and counters line up digit for digit.
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  /// Declared in pubspec.yaml `fonts:` from the bundled files in
  /// assets/google_fonts/ (one family, so each weight uses its real file).
  static const String fontFamily = 'GolosText';

  /// Slightly tight tracking for big titles (28) and big numbers (44: -1).
  static const double titleTracking = -0.3;

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: brand,
        primary: brand,
        onPrimary: onBrand,
        surface: surface,
        error: danger,
      ),
      scaffoldBackgroundColor: background,
      fontFamily: fontFamily,
    );

    final textTheme = _withoutTracking(
      base.textTheme.apply(
        fontFamily: fontFamily,
        bodyColor: textPrimary,
        displayColor: textPrimary,
      ),
    );

    return base.copyWith(
      textTheme: textTheme,
      primaryTextTheme: _withoutTracking(
        base.primaryTextTheme.apply(fontFamily: fontFamily),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 64,
        titleSpacing: 4,
        titleTextStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: textPrimary,
          height: 1.2,
          letterSpacing: titleTracking,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: brand,
          foregroundColor: onBrand,
          disabledBackgroundColor: fill,
          disabledForegroundColor: textMuted,
          minimumSize: const Size.fromHeight(buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            letterSpacing: 0,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: brand,
          backgroundColor: surface,
          minimumSize: const Size.fromHeight(buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          side: const BorderSide(color: inputBorder, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            letterSpacing: 0,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: brand,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            letterSpacing: 0,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        constraints: const BoxConstraints(minHeight: inputHeight),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: _inputBorder(inputBorder),
        enabledBorder: _inputBorder(inputBorder),
        focusedBorder: _inputBorder(brand, width: 2),
        errorBorder: _inputBorder(danger),
        focusedErrorBorder: _inputBorder(danger, width: 2),
        hintStyle: const TextStyle(color: textMuted, fontSize: 17),
        labelStyle: const TextStyle(color: textMuted),
        helperStyle: const TextStyle(color: textMuted, fontSize: 13),
        errorStyle: const TextStyle(color: danger, fontSize: 13),
        suffixIconColor: textMuted,
        prefixIconColor: textMuted,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? brand : null,
        ),
        checkColor: const WidgetStatePropertyAll(onBrand),
        side: const BorderSide(color: inputBorder, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? onBrand : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? brand : null,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: brand,
        circularTrackColor: ringTrack,
        linearTrackColor: ringTrack,
      ),
      dividerTheme: const DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: const ListTileThemeData(
        minVerticalPadding: 12,
        iconColor: brand,
        textColor: textPrimary,
      ),
      chipTheme: base.chipTheme.copyWith(
        side: const BorderSide(color: border),
        backgroundColor: surface,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
        titleTextStyle: const TextStyle(
          fontFamily: fontFamily,
          letterSpacing: 0,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          letterSpacing: 0,
          fontSize: 16,
          color: textPrimary,
          height: 1.4,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: inputBorder,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
        ),
      ),
      datePickerTheme: const DatePickerThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
      ),
      timePickerTheme: const TimePickerThemeData(backgroundColor: surface),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        elevation: 0,
        height: 76,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 26,
            color: states.contains(WidgetState.selected) ? brand : textMuted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: fontFamily,
            letterSpacing: 0,
            fontSize: 13,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? brand : textMuted,
          ),
        ),
      ),
    );
  }

  /// Material's default text theme adds tracking (up to 0.5) that makes
  /// Golos Text look wider than the mockups; the design uses none.
  static TextTheme _withoutTracking(TextTheme theme) {
    TextStyle? zero(TextStyle? style) => style?.copyWith(letterSpacing: 0);
    return theme.copyWith(
      displayLarge: zero(theme.displayLarge),
      displayMedium: zero(theme.displayMedium),
      displaySmall: zero(theme.displaySmall),
      headlineLarge: zero(theme.headlineLarge),
      headlineMedium: zero(theme.headlineMedium),
      headlineSmall: zero(theme.headlineSmall),
      titleLarge: zero(theme.titleLarge),
      titleMedium: zero(theme.titleMedium),
      titleSmall: zero(theme.titleSmall),
      bodyLarge: zero(theme.bodyLarge),
      bodyMedium: zero(theme.bodyMedium),
      bodySmall: zero(theme.bodySmall),
      labelLarge: zero(theme.labelLarge),
      labelMedium: zero(theme.labelMedium),
      labelSmall: zero(theme.labelSmall),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, {double width = 1.5}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(radiusInput),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  /// A white card. No border: cards sit on the warm [background].
  static BoxDecoration cardDecoration({Color? color}) {
    return BoxDecoration(
      color: color ?? surface,
      borderRadius: BorderRadius.circular(radius),
    );
  }
}

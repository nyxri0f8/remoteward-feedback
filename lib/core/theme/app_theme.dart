import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// "Vault" design system — true-black, grouped-row, large-title UI
/// (Revolut / iOS Settings lineage) built on Material 3 components.
class V {
  V._();
  // Surfaces
  static const bg = Color(0xFF000000);
  static const card = Color(0xFF1C1C1E);
  static const cardHi = Color(0xFF2C2C2E);
  static const hairline = Color(0xFF38383A);
  // Text
  static const text = Color(0xFFFFFFFF);
  static const text2 = Color(0xFF8E8E93);
  static const text3 = Color(0xFF636366);
  // Accent + status
  static const accent = Color(0xFF6E8BFF);
  static const green = Color(0xFF30D158);
  static const red = Color(0xFFFF453A);
  static const orange = Color(0xFFFF9F0A);
  static const yellow = Color(0xFFFFD60A);
}

class AppTheme {
  AppTheme._();

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      surface: V.bg,
      onSurface: V.text,
      primary: V.text,
      onPrimary: V.bg,
      secondary: V.accent,
      onSecondary: V.text,
      error: V.red,
      onError: V.text,
      surfaceContainerLowest: V.bg,
      surfaceContainerLow: V.card,
      surfaceContainer: V.card,
      surfaceContainerHigh: V.cardHi,
      surfaceContainerHighest: V.cardHi,
      outline: V.hairline,
      outlineVariant: V.hairline,
      onSurfaceVariant: V.text2,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: V.bg,
      splashFactory: InkSparkle.splashFactory,
    );
    final t = base.textTheme.apply(bodyColor: V.text, displayColor: V.text);
    return base.copyWith(
      textTheme: t.copyWith(
        displaySmall: t.displaySmall?.copyWith(
            fontSize: 40, fontWeight: FontWeight.w700, letterSpacing: -1.4, height: 1.05),
        headlineLarge: t.headlineLarge?.copyWith(
            fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -1.1, height: 1.08),
        headlineSmall: t.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700, letterSpacing: -0.6),
        titleMedium: t.titleMedium?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -0.2),
        bodyLarge: t.bodyLarge?.copyWith(fontSize: 16, letterSpacing: -0.2),
        bodyMedium: t.bodyMedium?.copyWith(color: V.text2, letterSpacing: -0.1),
        labelMedium: t.labelMedium?.copyWith(color: V.text2, letterSpacing: 0),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: V.accent,
        selectionColor: Color(0x556E8BFF),
        selectionHandleColor: V.accent,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
        isDense: true,
        contentPadding: EdgeInsets.zero,
        hintStyle: TextStyle(color: V.text3),
        errorStyle: TextStyle(color: V.red, fontSize: 12, height: 1.4),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? V.green : V.cardHi),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        thumbIcon: const WidgetStatePropertyAll(null),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: V.card,
        modalBackgroundColor: V.card,
        showDragHandle: true,
        dragHandleColor: V.text3,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: V.card,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: V.cardHi,
        contentTextStyle: TextStyle(color: V.text),
        shape: StadiumBorder(),
        elevation: 0,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: V.text),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
      }),
      appBarTheme: const AppBarTheme(
        backgroundColor: V.bg,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
    );
  }
}

class Radii {
  Radii._();
  static const double sm = 10;
  static const double md = 16;
  static const double lg = 22;
  static const double xl = 28;
}

class Gap {
  Gap._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 32;
  static const double xxl = 48;
}

class Motion {
  Motion._();
  static const Duration short = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 320);
  static const Duration long = Duration(milliseconds: 480);
  static const Curve emphasized = Curves.easeInOutCubicEmphasized;
  static const Curve emphasizedDecelerate = Cubic(0.05, 0.7, 0.1, 1.0);
  static const Curve spring = Cubic(0.34, 1.36, 0.64, 1);
}

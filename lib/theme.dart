import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  AppColors._();
  static const honey = Color(0xFFE39B17);
  static const honeyDark = Color(0xFFB8760A);
  static const honeySoft = Color(0xFFFFF3D9);
  static const navy = Color(0xFF1C2A44);
  static const navySoft = Color(0xFF2C3E60);
  static const bg = Color(0xFFFAF7F1);
  static const text = Color(0xFF1C2A44);
  static const muted = Color(0xFF6E7689);
  static const border = Color(0xFFECE4D4);
  static const track = Color(0xFFF3EEE4);
  static const success = Color(0xFF2E9A68);
  static const successSoft = Color(0xFFE3F4EC);
  static const danger = Color(0xFFD64B3C);
  static const dangerSoft = Color(0xFFFCECE9);
  static const info = Color(0xFF3B78D0);
}

class Sp {
  Sp._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

class Rd {
  Rd._();
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
}

class AppShadow {
  AppShadow._();
  static List<BoxShadow> get soft => [
        BoxShadow(
          color: const Color(0xFF1C2A44).withValues(alpha: 0.06),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];
}

/// Cairo text style with the right weight file (never a faux bold).
TextStyle tx(double size, {FontWeight w = FontWeight.w400, Color? c, double? h}) {
  return GoogleFonts.cairo(fontSize: size, fontWeight: w, color: c ?? AppColors.text, height: h);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.honey,
    primary: AppColors.honey,
    secondary: AppColors.navy,
    surface: Colors.white,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, scaffoldBackgroundColor: AppColors.bg);
  final tt = GoogleFonts.cairoTextTheme(base.textTheme).apply(bodyColor: AppColors.text, displayColor: AppColors.text);
  final outline = OutlineInputBorder(
    borderRadius: BorderRadius.circular(Rd.md),
    borderSide: const BorderSide(color: AppColors.border),
  );
  return base.copyWith(
    textTheme: tt.copyWith(
      headlineSmall: tx(24, w: FontWeight.w900, h: 1.35),
      titleLarge: tx(20, w: FontWeight.w800, h: 1.35),
      titleMedium: tx(16.5, w: FontWeight.w800, h: 1.4),
      titleSmall: tx(14.5, w: FontWeight.w700, h: 1.4),
      bodyLarge: tx(15, h: 1.7),
      bodyMedium: tx(14, h: 1.6),
      bodySmall: tx(12.5, h: 1.5, c: AppColors.muted),
      labelLarge: tx(14, w: FontWeight.w800),
      labelMedium: tx(12, w: FontWeight.w700),
      labelSmall: tx(11, w: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.bg,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.navy,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: tx(18, w: FontWeight.w800, c: AppColors.navy),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.honey,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.border,
        disabledForegroundColor: AppColors.muted,
        minimumSize: const Size(64, 54),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rd.md)),
        textStyle: tx(15.5, w: FontWeight.w800),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.navy,
        minimumSize: const Size(64, 50),
        side: const BorderSide(color: AppColors.border, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rd.md)),
        textStyle: tx(14.5, w: FontWeight.w800),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.honeyDark,
        textStyle: tx(14, w: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: tx(14, c: AppColors.muted),
      prefixIconColor: AppColors.muted,
      suffixIconColor: AppColors.muted,
      border: outline,
      enabledBorder: outline,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Rd.md),
        borderSide: const BorderSide(color: AppColors.honey, width: 1.6),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.honeySoft,
      height: 72,
      elevation: 0,
      labelTextStyle: WidgetStateProperty.resolveWith((s) {
        final sel = s.contains(WidgetState.selected);
        return tx(12, w: sel ? FontWeight.w800 : FontWeight.w600, c: sel ? AppColors.navy : AppColors.muted);
      }),
      iconTheme: WidgetStateProperty.resolveWith((s) {
        final sel = s.contains(WidgetState.selected);
        return IconThemeData(color: sel ? AppColors.honeyDark : AppColors.muted, size: 24);
      }),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.honey,
      foregroundColor: Colors.white,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rd.md)),
      extendedTextStyle: tx(14.5, w: FontWeight.w800, c: Colors.white),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.navy,
      contentTextStyle: tx(13.5, w: FontWeight.w600, c: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rd.sm)),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1, space: 1),
    sliderTheme: const SliderThemeData(
      activeTrackColor: AppColors.honey,
      inactiveTrackColor: AppColors.track,
      thumbColor: AppColors.honey,
      trackHeight: 6,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.success : null),
    ),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Colors.white, surfaceTintColor: Colors.transparent),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.honey),
  );
}

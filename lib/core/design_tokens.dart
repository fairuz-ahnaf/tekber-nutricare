// Generated from tokens.json (DS v2.0). Light theme only.
import 'package:flutter/material.dart';

abstract final class NutriCareColors {
  static const forest = Color(0xFF305049);
  static const forestPressed = Color(0xFF223934);
  static const sage = Color(0xFF619A8D);
  static const sagePressed = Color(0xFF4E8073);
  static const leaf = Color(0xFF448417);
  static const wheat = Color(0xFFEFD1A9);
  static const mist = Color(0xFFCED4D3);
  static const snow = Color(0xFFF1EEEE);
  static const textPrimary = Color(0xFF1C2B28);
  static const textSecondary = Color(0xFF5F6E6B);
  static const textTertiary = Color(0xFF93A09D);
  static const textOnBrand = Color(0xFFFFFFFF);
  static const textOnBrandMuted = Color(0xFFC3D2CE);
  static const link = Color(0xFF305049);
  static const appBg = Color(0xFFF1EEEE);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceSubtle = Color(0xFFF7F5F5);
  static const surfaceBrand = Color(0xFF305049);
  static const surfaceWarm = Color(0xFFFBF4EA);
  static const border = Color(0xFFCED4D3);
  static const borderFocus = Color(0xFF619A8D);
  static const buttonPrimaryBg = Color(0xFF305049);
  static const disabledBg = Color(0xFFE3E6E5);
  static const disabledText = Color(0xFFA7B0AE);
  static const progress = Color(0xFF448417);
  static const success = Color(0xFF448417);
  static const successBg = Color(0xFFEEF5E8);
  static const warning = Color(0xFFD98E2B);
  static const warningBg = Color(0xFFFBF1E3);
  static const error = Color(0xFFC2483D);
  static const errorBg = Color(0xFFF8E9E7);
  static const info = Color(0xFF3C7A9E);
  static const infoBg = Color(0xFFE8F1F6);
}

abstract final class NutriCareSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
  static const double screenMargin = 20;
}

abstract final class NutriCareRadius {
  static const double badge = 8;
  static const double input = 14;
  static const double card = 24;
  static const double sheet = 28;
  static const double full = 9999;
}

abstract final class NutriCareElevation {
  static const e1 = [BoxShadow(offset: Offset(0, 2), blurRadius: 8, color: Color(0x1A1C2B28))];
  static const e2 = [BoxShadow(offset: Offset(0, 8), blurRadius: 24, color: Color(0x261C2B28))];
}

abstract final class NutriCareText {
  static const family = 'Manrope'; // bundle the font in pubspec.yaml
  static const display = TextStyle(fontFamily: family, fontSize: 32, height: 40/32, fontWeight: FontWeight.w700, color: NutriCareColors.textPrimary);
  static const heading1 = TextStyle(fontFamily: family, fontSize: 24, height: 32/24, fontWeight: FontWeight.w700, color: NutriCareColors.textPrimary);
  static const heading2 = TextStyle(fontFamily: family, fontSize: 20, height: 28/20, fontWeight: FontWeight.w600, color: NutriCareColors.textPrimary);
  static const title = TextStyle(fontFamily: family, fontSize: 17, height: 24/17, fontWeight: FontWeight.w600, color: NutriCareColors.textPrimary);
  static const body = TextStyle(fontFamily: family, fontSize: 15, height: 22/15, fontWeight: FontWeight.w400, color: NutriCareColors.textPrimary);
  static const button = TextStyle(fontFamily: family, fontSize: 15, height: 20/15, fontWeight: FontWeight.w700, color: NutriCareColors.textPrimary);
  static const label = TextStyle(fontFamily: family, fontSize: 14, height: 20/14, fontWeight: FontWeight.w600, color: NutriCareColors.textPrimary);
  static const caption = TextStyle(fontFamily: family, fontSize: 13, height: 18/13, fontWeight: FontWeight.w500, color: NutriCareColors.textPrimary);
  static const overline = TextStyle(fontFamily: family, fontSize: 11, height: 16/11, fontWeight: FontWeight.w700, letterSpacing: 0.88, color: NutriCareColors.textPrimary);
}

ThemeData nutriCareTheme() => ThemeData(
      useMaterial3: true,
      fontFamily: NutriCareText.family,
      scaffoldBackgroundColor: NutriCareColors.appBg,
      colorScheme: ColorScheme.fromSeed(seedColor: NutriCareColors.forest).copyWith(
        primary: NutriCareColors.buttonPrimaryBg,
        onPrimary: NutriCareColors.textOnBrand,
        surface: NutriCareColors.surface,
        onSurface: NutriCareColors.textPrimary,
        error: NutriCareColors.error,
        outline: NutriCareColors.border,
      ),
    );

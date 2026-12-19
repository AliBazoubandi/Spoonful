import 'package:flutter/material.dart';

/// App color palette for Spoonful (اسپونفول)
/// Warm, friendly, cheerful with good-vibes energy.
/// Soft pastels, cream/warm neutrals, saffron/amber, avocado green, and terracotta.
class AppColors {
  AppColors._();

  // Primary & Accents
  static const Color primary = Color(0xFFE58A3C); // Warm Saffron / Amber
  static const Color primaryLight = Color(0xFFFFF4E8);
  static const Color primaryContainerLight = Color(0xFFFFE0B2);
  static const Color primaryDark = Color(0xFFB8641B);

  static const Color secondary = Color(0xFF5B9E78); // Fresh Avocado Green
  static const Color secondaryLight = Color(0xFFEBF5EE);
  static const Color secondaryDark = Color(0xFF386B50);
  static const Color primaryEmerald = secondary;

  static const Color accent = Color(0xFFEE6C4D); // Cheerful Terracotta Coral
  static const Color accentLight = Color(0xFFFDEEE9);
  static const Color accentSaffron = primary;
  static const Color accentTerracotta = accent;

  // Background & Surfaces (Light)
  static const Color backgroundLight = Color(0xFFFAF7F2); // Warm Cream Neutral
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color cardLight = Color(0xFFF4ECE4);
  static const Color borderLight = Color(0xFFE8DFD5);

  // Background & Surfaces (Dark)
  static const Color backgroundDark = Color(0xFF19181B); // Slate Charcoal Warm
  static const Color surfaceDark = Color(0xFF232227);
  static const Color cardDark = Color(0xFF2D2B32);
  static const Color surfaceSubtleDark = Color(0xFF2D2B32);
  static const Color borderDark = Color(0xFF3B3942);

  // Text Colors
  static const Color textPrimaryLight = Color(0xFF2C2724);
  static const Color textSecondaryLight = Color(0xFF766E65);
  static const Color textMutedLight = Color(0xFFA59D93);

  static const Color textPrimaryDark = Color(0xFFF5EFEB);
  static const Color textSecondaryDark = Color(0xFFB8B0A6);
  static const Color textMutedDark = Color(0xFF7A746B);

  // Macro Palette (Clear, Harmonious, Scannable)
  static const Color calorie = Color(0xFFE58A3C); // Warm Flame
  static const Color macroCalorie = calorie;
  static const Color protein = Color(0xFF6B66DA); // Soft Royal Violet
  static const Color macroProtein = protein;
  static const Color proteinLight = Color(0xFFECEBFC);
  static const Color carbs = Color(0xFFE8A838); // Golden Wheat
  static const Color macroCarbs = carbs;
  static const Color carbsLight = Color(0xFFFCF4E3);
  static const Color fat = Color(0xFFE05A6D); // Rose Coral
  static const Color macroFat = fat;
  static const Color fatLight = Color(0xFFFCEAEF);

  // Status & Hints (Gentle, Non-shaming)
  static const Color success = Color(0xFF4CAF79);
  static const Color warning = Color(0xFFE89A38);
  static const Color hintSoft = Color(0xFFF9A825);
  static const Color hintSoftBg = Color(0xFFFFF8E1);
  static const Color errorSoft = Color(0xFFE57373);
}

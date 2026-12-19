import 'package:flutter/material.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/meal_models.dart';

/// Top summary banner displaying daily calorie and macro intake totals.
class DailyMacroBar extends StatelessWidget {
  final DailyTotals totals;

  const DailyMacroBar({
    super.key,
    required this.totals,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      elevation: 1,
      color: isDark ? AppColors.surfaceDark : AppColors.primaryLight.withValues(alpha: 0.4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        side: BorderSide(
          color: isDark ? AppColors.borderDark : AppColors.primary.withValues(alpha: 0.3),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.lg,
          vertical: AppDimensions.md,
        ),
        child: Column(
          children: [
            // Top: Total Calories & Meals Count
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      PersianDigits.toPersian(totals.totalKcal.round()),
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: AppColors.primaryDark,
                          ),
                    ),
                    const SizedBox(width: AppDimensions.xs),
                    Text(
                      AppStrings.kcalUnit,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.md,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white10 : Colors.white,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                    border: Border.all(
                      color: isDark ? AppColors.borderDark : AppColors.borderLight,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.restaurant_menu_rounded, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        '${PersianDigits.toPersian(totals.mealCount)} وعده (${PersianDigits.toPersian(totals.itemCount)} قلم)',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),
            const Divider(height: 1),
            const SizedBox(height: AppDimensions.sm),

            // Bottom: 3 Macro Badges
            Row(
              children: [
                Expanded(
                  child: _buildMacroItem(
                    context,
                    label: AppStrings.protein,
                    grams: totals.totalProtein,
                    color: AppColors.protein,
                    bgColor: isDark ? const Color(0xFF23253A) : AppColors.proteinLight,
                  ),
                ),
                const SizedBox(width: AppDimensions.xs),
                Expanded(
                  child: _buildMacroItem(
                    context,
                    label: AppStrings.carbs,
                    grams: totals.totalCarbs,
                    color: AppColors.carbs,
                    bgColor: isDark ? const Color(0xFF332B18) : AppColors.carbsLight,
                  ),
                ),
                const SizedBox(width: AppDimensions.xs),
                Expanded(
                  child: _buildMacroItem(
                    context,
                    label: AppStrings.fat,
                    grams: totals.totalFat,
                    color: AppColors.fat,
                    bgColor: isDark ? const Color(0xFF351F26) : AppColors.fatLight,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMacroItem(
    BuildContext context, {
    required String label,
    required double grams,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.xs,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            PersianDigits.formatMacro(grams, showUnit: true),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

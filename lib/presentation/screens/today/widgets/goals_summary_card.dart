import 'package:flutter/material.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/domain/models/meal_models.dart';
import 'package:spoonful/domain/models/settings_models.dart';
import 'package:spoonful/presentation/screens/onboarding/tdee_calculator_screen.dart';
import 'package:spoonful/presentation/widgets/calorie_ring.dart';
import 'package:spoonful/presentation/widgets/macro_progress_bar.dart';

/// Interactive summary card on the Today screen displaying the animated calorie ring,
/// macro progress bars, and encouraging non-shaming coaching notes.
class GoalsSummaryCard extends StatelessWidget {
  final DailyTotals totals;
  final UserSettingsEntity settings;
  final VoidCallback onOpenGoalsEditor;

  const GoalsSummaryCard({
    super.key,
    required this.totals,
    required this.settings,
    required this.onOpenGoalsEditor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (!settings.hasGoals) {
      return _buildNoGoalsCard(context, isDark);
    }

    final isOverGoal = totals.totalKcal > (settings.dailyKcalGoal ?? 0);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        side: BorderSide(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          children: [
            // Top Row: Header & Edit Goals Button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.track_changes_rounded, size: 20, color: AppColors.primary),
                    const SizedBox(width: AppDimensions.xs),
                    Text(
                      'خلاصه کالری و هدف امروز',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  tooltip: 'ویرایش اهداف',
                  visualDensity: VisualDensity.compact,
                  onPressed: onOpenGoalsEditor,
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),

            // Main Content: Calorie Ring & Macro Bars
            LayoutBuilder(
              builder: (context, constraints) {
                // If wide enough (e.g. tablet or desktop), display side by side
                if (constraints.maxWidth > 420) {
                  return Row(
                    children: [
                      CalorieRing(
                        eatenKcal: totals.totalKcal,
                        goalKcal: settings.dailyKcalGoal!,
                        size: 160,
                      ),
                      const SizedBox(width: AppDimensions.xl),
                      Expanded(
                        child: Column(
                          children: [
                            MacroProgressBar(
                              label: AppStrings.protein,
                              currentGrams: totals.totalProtein,
                              goalGrams: settings.proteinGoalG,
                              color: AppColors.protein,
                            ),
                            const SizedBox(height: AppDimensions.sm),
                            MacroProgressBar(
                              label: AppStrings.carbs,
                              currentGrams: totals.totalCarbs,
                              goalGrams: settings.carbsGoalG,
                              color: AppColors.carbs,
                            ),
                            const SizedBox(height: AppDimensions.sm),
                            MacroProgressBar(
                              label: AppStrings.fat,
                              currentGrams: totals.totalFat,
                              goalGrams: settings.fatGoalG,
                              color: AppColors.fat,
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }

                // Standard phone vertical layout
                return Column(
                  children: [
                    CalorieRing(
                      eatenKcal: totals.totalKcal,
                      goalKcal: settings.dailyKcalGoal!,
                      size: 165,
                    ),
                    const SizedBox(height: AppDimensions.lg),
                    MacroProgressBar(
                      label: AppStrings.protein,
                      currentGrams: totals.totalProtein,
                      goalGrams: settings.proteinGoalG,
                      color: AppColors.protein,
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    MacroProgressBar(
                      label: AppStrings.carbs,
                      currentGrams: totals.totalCarbs,
                      goalGrams: settings.carbsGoalG,
                      color: AppColors.carbs,
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    MacroProgressBar(
                      label: AppStrings.fat,
                      currentGrams: totals.totalFat,
                      goalGrams: settings.fatGoalG,
                      color: AppColors.fat,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppDimensions.md),

            // Friendly Non-shaming Coaching Banner
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.md,
                vertical: AppDimensions.sm,
              ),
              decoration: BoxDecoration(
                color: isOverGoal
                    ? (isDark ? const Color(0xFF382326) : AppColors.accentLight)
                    : (isDark ? Colors.white.withValues(alpha: 0.05) : AppColors.primaryLight),
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              ),
              child: Row(
                children: [
                  Text(
                    isOverGoal ? '🌱' : '✨',
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Expanded(
                    child: Text(
                      isOverGoal ? AppStrings.overGoalGentle : AppStrings.onTrack,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: isOverGoal
                                ? AppColors.accentTerracotta
                                : (isDark ? AppColors.textPrimaryDark : AppColors.primaryDark),
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoGoalsCard(BuildContext context, bool isDark) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        side: BorderSide(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.xl),
        child: Column(
          children: [
            const Text('🎯', style: TextStyle(fontSize: 42)),
            const SizedBox(height: AppDimensions.sm),
            Text(
              'هدف روزانه هنوز تنظیم نشده است',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              AppStrings.setGoalPrompt,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.md),
            FilledButton.icon(
              onPressed: () => TdeeCalculatorScreen.show(context),
              icon: const Icon(Icons.calculate_rounded, size: 18),
              label: const Text('محاسبه هوشمند کالری (TDEE)'),
            ),
            const SizedBox(height: AppDimensions.xs),
            TextButton.icon(
              onPressed: onOpenGoalsEditor,
              icon: const Icon(Icons.flag_rounded, size: 16),
              label: const Text(AppStrings.setGoalButton),
            ),
          ],
        ),
      ),
    );
  }
}

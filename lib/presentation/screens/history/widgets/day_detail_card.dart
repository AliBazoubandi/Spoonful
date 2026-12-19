import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/presentation/state/history_providers.dart';
import 'package:spoonful/presentation/state/meal_providers.dart';
import 'package:spoonful/presentation/state/settings_providers.dart';

class DayDetailCard extends ConsumerWidget {
  const DayDetailCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final selectedDate = ref.watch(historySelectedDateProvider);
    final mealsAsync = ref.watch(historySelectedDateMealsProvider);
    final settings = ref.watch(userSettingsProvider);

    final today = JalaliUtils.now();
    final isToday = JalaliUtils.isSameDay(selectedDate, today);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Header with full Jalali date
            Row(
              children: [
                Icon(
                  Icons.event_note_rounded,
                  color: theme.colorScheme.primary,
                  size: 22,
                ),
                const SizedBox(width: AppDimensions.xs),
                Expanded(
                  child: Text(
                    JalaliUtils.formatFullDate(selectedDate),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (isToday)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      AppStrings.today,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const Divider(height: AppDimensions.md),

            // 2. Meals content
            mealsAsync.when(
              data: (meals) {
                if (meals.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppDimensions.md,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.restaurant_outlined,
                          size: 36,
                          color: theme.colorScheme.outline,
                        ),
                        const SizedBox(height: AppDimensions.sm),
                        Text(
                          'در این روز وعده‌ای ثبت نشده است.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppDimensions.md),
                        FilledButton.tonalIcon(
                          onPressed: () {
                            ref.read(selectedDateProvider.notifier).state =
                                selectedDate;
                            context.go('/today');
                          },
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('ثبت وعده برای این روز'),
                        ),
                      ],
                    ),
                  );
                }

                // Aggregate day totals
                double totalKcal = 0;
                double totalP = 0;
                double totalC = 0;
                double totalF = 0;
                for (final m in meals) {
                  totalKcal += m.totalKcal;
                  totalP += m.totalProtein;
                  totalC += m.totalCarbs;
                  totalF += m.totalFat;
                }

                final goalKcal = settings.dailyKcalGoal;
                final hasGoal = goalKcal != null && goalKcal > 0;
                final diffKcal = hasGoal ? goalKcal - totalKcal : null;
                final withinGoalTolerance =
                    hasGoal && totalKcal <= goalKcal * 1.05;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Calories and Goal Bar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'مجموع کالری: ${PersianDigits.format(totalKcal.round())} کیلوکالری',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (diffKcal != null)
                          Text(
                            diffKcal >= 0
                                ? '${PersianDigits.format(diffKcal.round())} مانده'
                                : (withinGoalTolerance
                                    ? 'در محدوده هدف'
                                    : '${PersianDigits.format(diffKcal.abs().round())} بیشتر از هدف'),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: withinGoalTolerance
                                  ? Colors.green.shade700
                                  : Colors.orange.shade800,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                    if (hasGoal) ...[
                      const SizedBox(height: AppDimensions.xs),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (totalKcal / goalKcal).clamp(0.0, 1.0),
                          minHeight: 8,
                          backgroundColor:
                              theme.colorScheme.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation(
                            withinGoalTolerance
                                ? theme.colorScheme.primary
                                : Colors.orange.shade700,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppDimensions.sm),

                    // Macro breakdown chips
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildMacroTag(
                          label: 'پروتئین',
                          grams: totalP,
                          color: AppColors.macroProtein,
                          theme: theme,
                        ),
                        _buildMacroTag(
                          label: 'کربوهیدرات',
                          grams: totalC,
                          color: AppColors.macroCarbs,
                          theme: theme,
                        ),
                        _buildMacroTag(
                          label: 'چربی',
                          grams: totalF,
                          color: AppColors.macroFat,
                          theme: theme,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.md),

                    // List of meals
                    Text(
                      'وعده‌های ثبت‌شده (${PersianDigits.format(meals.length)} وعده):',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.xs),
                    ...meals.map((meal) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: AppDimensions.xs),
                            Expanded(
                              child: Text(
                                meal.title,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Text(
                              '${PersianDigits.format(meal.items.length)} قلم • ${PersianDigits.format(meal.totalKcal.round())} ک‌کال',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: AppDimensions.md),

                    // Switch to today action button
                    OutlinedButton.icon(
                      onPressed: () {
                        ref.read(selectedDateProvider.notifier).state =
                            selectedDate;
                        context.go('/today');
                      },
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: const Text('مشاهده و ویرایش در صفحه امروز'),
                    ),
                  ],
                );
              },
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(AppDimensions.md),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, _) => Text('خطا: $err'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMacroTag({
    required String label,
    required double grams,
    required Color color,
    required ThemeData theme,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '$label: ${PersianDigits.formatOneDecimal(grams)} گ',
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

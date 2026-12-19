import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/presentation/state/history_providers.dart';
import 'package:spoonful/presentation/state/settings_providers.dart';

/// 7-day calorie bars, macro calorie % split, protein hits, and gentle streak (F-09).
class WeeklyInsightsCard extends ConsumerWidget {
  const WeeklyInsightsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final insightsAsync = ref.watch(weeklyInsightsProvider);
    final settings = ref.watch(userSettingsProvider);
    final goalKcal = settings.dailyKcalGoal;

    return insightsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (insights) {
        if (insights.days.isEmpty) return const SizedBox.shrink();

        double maxY = goalKcal ?? 2000.0;
        for (final d in insights.days) {
          if (d.kcal > maxY) maxY = d.kcal;
        }
        maxY = (maxY * 1.15).ceilToDouble();

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.bar_chart_rounded,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: AppDimensions.xs),
                    Expanded(
                      child: Text(
                        'آنالیز ۷ روز گذشته',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (insights.gentleStreakDays > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainerLight.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${PersianDigits.toPersian(insights.gentleStreakDays)} روز ثبت پیاپی ✨',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppDimensions.md),
                SizedBox(
                  height: 140,
                  child: BarChart(
                    BarChartData(
                      maxY: maxY,
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      extraLinesData: ExtraLinesData(
                        horizontalLines: [
                          if (goalKcal != null && goalKcal > 0)
                            HorizontalLine(
                              y: goalKcal,
                              color: AppColors.primary.withValues(alpha: 0.6),
                              strokeWidth: 1.5,
                              dashArray: const [5, 4],
                            ),
                        ],
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              final idx = value.toInt();
                              if (idx < 0 || idx >= insights.days.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  insights.days[idx].labelFa,
                                  style: theme.textTheme.labelSmall,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: List.generate(insights.days.length, (i) {
                        final d = insights.days[i];
                        final over = goalKcal != null &&
                            goalKcal > 0 &&
                            d.kcal > goalKcal * 1.05;
                        return BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: d.kcal,
                              width: 16,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                              color: !d.hasMeals
                                  ? theme.colorScheme.outlineVariant
                                  : (over
                                      ? AppColors.accentTerracotta
                                      : AppColors.primary),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.sm),
                if (insights.trackedDaysCount > 0) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _stat(
                        context,
                        'میانگین کالری',
                        PersianDigits.formatCalories(insights.avgKcal),
                      ),
                      _stat(
                        context,
                        'روزهای در هدف',
                        '${PersianDigits.toPersian(insights.daysWithinGoal)} از ${PersianDigits.toPersian(insights.trackedDaysCount)}',
                      ),
                      _stat(
                        context,
                        'پروتئین ≥۸۰٪',
                        '${PersianDigits.toPersian(insights.proteinHitDays)} روز',
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  // Macro calorie split bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      height: 8,
                      child: Row(
                        children: [
                          if (insights.proteinPercent > 0)
                            Expanded(
                              flex: insights.proteinPercent.round().clamp(1, 100),
                              child: Container(color: AppColors.protein),
                            ),
                          if (insights.carbsPercent > 0)
                            Expanded(
                              flex: insights.carbsPercent.round().clamp(1, 100),
                              child: Container(color: AppColors.carbs),
                            ),
                          if (insights.fatPercent > 0)
                            Expanded(
                              flex: insights.fatPercent.round().clamp(1, 100),
                              child: Container(color: AppColors.fat),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'سهم کالری: پروتئین ${PersianDigits.toPersian(insights.proteinPercent.round())}٪ • کربو ${PersianDigits.toPersian(insights.carbsPercent.round())}٪ • چربی ${PersianDigits.toPersian(insights.fatPercent.round())}٪',
                    style: theme.textTheme.labelSmall,
                    textAlign: TextAlign.center,
                  ),
                ] else
                  Text(
                    'با ثبت وعده‌های این هفته، نمودار و تحلیل روند شما اینجا ظاهر می‌شود.',
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _stat(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(label, style: theme.textTheme.labelSmall),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/presentation/screens/history/widgets/day_detail_card.dart';
import 'package:spoonful/presentation/screens/history/widgets/jalali_calendar_grid.dart';
import 'package:spoonful/presentation/screens/history/widgets/weekly_insights_card.dart';
import 'package:spoonful/presentation/state/history_providers.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final monthStats = ref.watch(historyMonthStatsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.navHistory),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(historyMonthDaysStreamProvider);
          ref.invalidate(historySelectedDateMealsProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppDimensions.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Weekly Insights Card (F-09)
              const WeeklyInsightsCard(),
              const SizedBox(height: AppDimensions.md),

              // 2. Monthly Overview Stats Card
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
                  side: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.insights_rounded,
                                size: 20,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: AppDimensions.xs),
                              Text(
                                'میانگین عملکرد ماهانه',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              monthStats.formattedYearMonth,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.md),

                      Row(
                        children: [
                          Expanded(
                            child: _buildStatItem(
                              context: context,
                              icon: Icons.local_fire_department_rounded,
                              iconColor: Colors.orange.shade700,
                              label: AppStrings.dailyKcalAvg,
                              value: monthStats.activeDaysCount > 0
                                  ? '${monthStats.formattedAvgKcal} ک‌کال'
                                  : '—',
                            ),
                          ),
                          Container(
                            height: 36,
                            width: 1,
                            color: theme.colorScheme.outlineVariant,
                          ),
                          Expanded(
                            child: _buildStatItem(
                              context: context,
                              icon: Icons.fitness_center_rounded,
                              iconColor: AppColors.macroProtein,
                              label: 'میانگین پروتئین',
                              value: monthStats.activeDaysCount > 0
                                  ? '${monthStats.formattedAvgProtein} گرم'
                                  : '—',
                            ),
                          ),
                          Container(
                            height: 36,
                            width: 1,
                            color: theme.colorScheme.outlineVariant,
                          ),
                          Expanded(
                            child: _buildStatItem(
                              context: context,
                              icon: Icons.event_available_rounded,
                              iconColor: Colors.teal,
                              label: 'روزهای ثبت‌شده',
                              value: monthStats.trackingDaysRatio,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.md),

              // 2. Jalali Monthly Calendar Grid
              const JalaliCalendarGrid(),
              const SizedBox(height: AppDimensions.md),

              // 3. Day Detail Card for selected date
              const DayDetailCard(),

              const SizedBox(height: AppDimensions.xl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(height: 2),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            fontSize: 10,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

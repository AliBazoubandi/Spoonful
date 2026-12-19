import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/history_models.dart';
import 'package:spoonful/presentation/state/history_providers.dart';

class JalaliCalendarGrid extends ConsumerWidget {
  const JalaliCalendarGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final selectedMonth = ref.watch(historySelectedMonthProvider);
    final selectedDate = ref.watch(historySelectedDateProvider);
    final daysMapAsync = ref.watch(historyMonthDaysStreamProvider);
    final daysMap = daysMapAsync.valueOrNull ?? const {};

    final today = JalaliUtils.now();
    final firstDayOfMonth = Jalali(selectedMonth.year, selectedMonth.month, 1);
    final daysInMonth = firstDayOfMonth.monthLength;
    // Weekday in shamsi_date: 1 is Saturday (شنبه) to 7 is Friday (جمعه).
    // Saturday offset is 0, Sunday is 1, ..., Friday is 6.
    final startWeekdayOffset = firstDayOfMonth.weekDay - 1;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.md),
        child: Column(
          children: [
            // 1. Month Switcher Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.chevron_right_rounded,
                    textDirection: TextDirection.ltr,
                  ),
                  tooltip: 'ماه قبل',
                  onPressed: () {
                    final prev = selectedMonth.addMonths(-1);
                    ref.read(historySelectedMonthProvider.notifier).state =
                        Jalali(prev.year, prev.month, 1);
                  },
                ),
                InkWell(
                  onTap: () {
                    // Jump to current month
                    final now = JalaliUtils.now();
                    ref.read(historySelectedMonthProvider.notifier).state =
                        Jalali(now.year, now.month, 1);
                    ref.read(historySelectedDateProvider.notifier).state = now;
                  },
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.sm,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${JalaliUtils.getMonthName(selectedMonth.month)} ${PersianDigits.toPersian(selectedMonth.year)}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (selectedMonth.year != today.year ||
                            selectedMonth.month != today.month) ...[
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'برو به ماه جاری',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onPrimaryContainer,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.chevron_left_rounded,
                    textDirection: TextDirection.ltr,
                  ),
                  tooltip: 'ماه بعد',
                  onPressed: () {
                    final next = selectedMonth.addMonths(1);
                    ref.read(historySelectedMonthProvider.notifier).state =
                        Jalali(next.year, next.month, 1);
                  },
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),

            // 2. Weekday Header Labels (ش، ی، د، س، چ، پ، ج)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: JalaliUtils.weekDayShortNames.map((dayName) {
                final isFriday = dayName == 'ج';
                return Expanded(
                  child: Center(
                    child: Text(
                      dayName,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isFriday
                            ? theme.colorScheme.error.withValues(alpha: 0.8)
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const Divider(height: AppDimensions.md),

            // 3. Days Grid
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: startWeekdayOffset + daysInMonth,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                childAspectRatio: 1.0,
              ),
              itemBuilder: (context, index) {
                if (index < startWeekdayOffset) {
                  return const SizedBox.shrink();
                }

                final dayNumber = index - startWeekdayOffset + 1;
                final dayJalali =
                    Jalali(selectedMonth.year, selectedMonth.month, dayNumber);
                final iso = JalaliUtils.toIsoDateFromJalali(dayJalali);
                final summary = daysMap[iso];

                final isToday = JalaliUtils.isSameDay(dayJalali, today);
                final isSelected = JalaliUtils.isSameDay(dayJalali, selectedDate);
                final isFriday = dayJalali.weekDay == 7;

                return InkWell(
                  onTap: () {
                    ref.read(historySelectedDateProvider.notifier).state =
                        dayJalali;
                  },
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? theme.colorScheme.primary
                          : (isToday
                              ? theme.colorScheme.primaryContainer
                                  .withValues(alpha: 0.4)
                              : Colors.transparent),
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusMd),
                      border: isToday && !isSelected
                          ? Border.all(
                              color: theme.colorScheme.primary,
                              width: 1.5,
                            )
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          PersianDigits.toPersian(dayNumber),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isToday || isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isSelected
                                ? theme.colorScheme.onPrimary
                                : (isFriday
                                    ? theme.colorScheme.error
                                    : theme.colorScheme.onSurface),
                          ),
                        ),
                        const SizedBox(height: 2),

                        // Calorie Achievement Status Dot
                        _buildStatusDot(
                          summary?.status ?? DayGoalStatus.none,
                          isSelected,
                          theme,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: AppDimensions.md),

            // 4. Calendar Legend
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildLegendItem(
                  color: Colors.green.shade600,
                  label: 'در محدوده هدف',
                  theme: theme,
                ),
                const SizedBox(width: AppDimensions.md),
                _buildLegendItem(
                  color: Colors.orange.shade700,
                  label: 'بیشتر از هدف',
                  theme: theme,
                ),
                const SizedBox(width: AppDimensions.md),
                _buildLegendItem(
                  color: theme.colorScheme.outlineVariant,
                  label: 'بدون ثبت',
                  theme: theme,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusDot(
    DayGoalStatus status,
    bool isSelected,
    ThemeData theme,
  ) {
    if (status == DayGoalStatus.none) {
      return const SizedBox(height: 5);
    }

    Color dotColor;
    switch (status) {
      case DayGoalStatus.achieved:
        dotColor = isSelected ? Colors.green.shade200 : Colors.green.shade600;
        break;
      case DayGoalStatus.exceeded:
        dotColor =
            isSelected ? Colors.amber.shade200 : Colors.orange.shade700;
        break;
      case DayGoalStatus.none:
        dotColor = Colors.transparent;
        break;
    }

    return Container(
      width: 5,
      height: 5,
      decoration: BoxDecoration(
        color: dotColor,
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _buildLegendItem({
    required Color color,
    required String label,
    required ThemeData theme,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 10,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

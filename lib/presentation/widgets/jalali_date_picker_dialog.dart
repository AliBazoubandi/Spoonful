import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';
import 'package:spoonful/core/utils/persian_digits.dart';

/// Shows a native Jalali (Persian) date picker dialog.
Future<Jalali?> showJalaliDatePicker({
  required BuildContext context,
  required Jalali initialDate,
  Jalali? firstDate,
  Jalali? lastDate,
}) {
  return showDialog<Jalali>(
    context: context,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: JalaliDatePickerDialog(
        initialDate: initialDate,
        firstDate: firstDate ?? Jalali(1390, 1, 1),
        lastDate: lastDate ?? JalaliUtils.now().addDays(365),
      ),
    ),
  );
}

class JalaliDatePickerDialog extends StatefulWidget {
  final Jalali initialDate;
  final Jalali firstDate;
  final Jalali lastDate;

  const JalaliDatePickerDialog({
    super.key,
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
  });

  @override
  State<JalaliDatePickerDialog> createState() => _JalaliDatePickerDialogState();
}

class _JalaliDatePickerDialogState extends State<JalaliDatePickerDialog> {
  late Jalali _selectedDate;
  late Jalali _viewMonth;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
    _viewMonth = Jalali(_selectedDate.year, _selectedDate.month, 1);
  }

  void _previousMonth() {
    final prev = _viewMonth.addMonths(-1);
    if (prev.year > widget.firstDate.year ||
        (prev.year == widget.firstDate.year && prev.month >= widget.firstDate.month)) {
      setState(() {
        _viewMonth = Jalali(prev.year, prev.month, 1);
      });
    }
  }

  void _nextMonth() {
    final next = _viewMonth.addMonths(1);
    if (next.year < widget.lastDate.year ||
        (next.year == widget.lastDate.year && next.month <= widget.lastDate.month)) {
      setState(() {
        _viewMonth = Jalali(next.year, next.month, 1);
      });
    }
  }

  bool _isDayDisabled(Jalali day) {
    if (day.compareTo(widget.firstDate) < 0) return true;
    if (day.compareTo(widget.lastDate) > 0) return true;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final today = JalaliUtils.now();

    final firstDayOfMonth = Jalali(_viewMonth.year, _viewMonth.month, 1);
    final daysInMonth = firstDayOfMonth.monthLength;
    final startWeekdayOffset = firstDayOfMonth.weekDay - 1; // 0=Sat, ..., 6=Fri

    final canGoPrev = _viewMonth.year > widget.firstDate.year ||
        (_viewMonth.year == widget.firstDate.year && _viewMonth.month > widget.firstDate.month);
    final canGoNext = _viewMonth.year < widget.lastDate.year ||
        (_viewMonth.year == widget.lastDate.year && _viewMonth.month < widget.lastDate.month);

    return AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'انتخاب تاریخ',
            style: theme.textTheme.labelMedium?.copyWith(
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            JalaliUtils.formatFullDate(_selectedDate),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Divider(height: 24),

            // Month switcher header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.chevron_right_rounded,
                    textDirection: TextDirection.ltr,
                  ),
                  tooltip: 'ماه قبل',
                  onPressed: canGoPrev ? _previousMonth : null,
                ),
                Text(
                  '${JalaliUtils.getMonthName(_viewMonth.month)} ${PersianDigits.toPersian(_viewMonth.year)}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.chevron_left_rounded,
                    textDirection: TextDirection.ltr,
                  ),
                  tooltip: 'ماه بعد',
                  onPressed: canGoNext ? _nextMonth : null,
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Weekday headers
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: JalaliUtils.weekDayShortNames.map((name) {
                return SizedBox(
                  width: 36,
                  child: Center(
                    child: Text(
                      name,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),

            // Days grid
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: startWeekdayOffset + daysInMonth,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),
              itemBuilder: (context, index) {
                if (index < startWeekdayOffset) {
                  return const SizedBox.shrink();
                }

                final dayNum = index - startWeekdayOffset + 1;
                final date = Jalali(_viewMonth.year, _viewMonth.month, dayNum);
                final isSelected = JalaliUtils.isSameDay(date, _selectedDate);
                final isToday = JalaliUtils.isSameDay(date, today);
                final isDisabled = _isDayDisabled(date);

                Color? bgColor;
                Color textColor;
                Border? border;

                if (isSelected) {
                  bgColor = theme.colorScheme.primary;
                  textColor = theme.colorScheme.onPrimary;
                } else if (isToday) {
                  bgColor = theme.colorScheme.primaryContainer.withValues(alpha: 0.35);
                  textColor = theme.colorScheme.primary;
                  border = Border.all(color: theme.colorScheme.primary, width: 1);
                } else if (isDisabled) {
                  textColor = isDark ? Colors.grey.shade700 : Colors.grey.shade400;
                } else {
                  textColor = theme.textTheme.bodyMedium?.color ?? Colors.black;
                }

                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                    onTap: isDisabled
                        ? null
                        : () {
                            setState(() {
                              _selectedDate = date;
                            });
                          },
                    child: Container(
                      decoration: BoxDecoration(
                        color: bgColor,
                        shape: BoxShape.circle,
                        border: border,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        PersianDigits.toPersian(dayNum),
                        style: TextStyle(
                          color: textColor,
                          fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('انصراف'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_selectedDate),
          child: const Text('تأیید'),
        ),
      ],
    );
  }
}

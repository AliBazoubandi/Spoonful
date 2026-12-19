import 'package:flutter/material.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/utils/persian_digits.dart';

/// Horizontal progress bar widget for a single macronutrient (Protein, Carbs, or Fat).
class MacroProgressBar extends StatelessWidget {
  final String label;
  final double currentGrams;
  final double? goalGrams;
  final Color color;
  final Color? backgroundColor;

  const MacroProgressBar({
    super.key,
    required this.label,
    required this.currentGrams,
    this.goalGrams,
    required this.color,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final goal = goalGrams ?? 0.0;
    final progress = goal > 0 ? (currentGrams / goal).clamp(0.0, 1.0) : 0.0;
    final remaining = (goal - currentGrams).clamp(0.0, double.infinity);
    final isCompleted = goal > 0 && currentGrams >= goal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Label and values
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            Row(
              children: [
                Text(
                  goal > 0
                      ? '${PersianDigits.formatMacro(currentGrams)} / ${PersianDigits.formatMacro(goal)} گ'
                      : PersianDigits.formatMacro(currentGrams, showUnit: true),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),

        // Animated Bar Track
        ClipRRect(
          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
          child: Container(
            height: 7,
            color: backgroundColor ??
                (isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : color.withValues(alpha: 0.15)),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.0, end: progress),
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeOutCubic,
                  builder: (context, animatedProgress, _) {
                    return Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        width: constraints.maxWidth * animatedProgress,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
        if (goal > 0) ...[
          const SizedBox(height: 3),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              isCompleted
                  ? 'هدف تکمیل شد ✨'
                  : '${PersianDigits.formatMacro(remaining)} گرم مانده',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: isCompleted
                    ? color
                    : (isDark ? Colors.white38 : Colors.black38),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

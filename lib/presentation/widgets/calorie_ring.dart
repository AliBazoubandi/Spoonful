import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/persian_digits.dart';

/// Smooth animated circular progress ring displaying eaten calories vs daily goal.
class CalorieRing extends StatelessWidget {
  final double eatenKcal;
  final double goalKcal;
  final double size;
  final double strokeWidth;

  const CalorieRing({
    super.key,
    required this.eatenKcal,
    required this.goalKcal,
    this.size = 170.0,
    this.strokeWidth = 14.0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final progress = goalKcal > 0 ? (eatenKcal / goalKcal).clamp(0.0, 1.5) : 0.0;
    final isOverGoal = eatenKcal > goalKcal && goalKcal > 0;
    final remaining = (goalKcal - eatenKcal).clamp(0.0, double.infinity);
    final overage = (eatenKcal - goalKcal).clamp(0.0, double.infinity);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: progress),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, animatedProgress, child) {
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Custom Painted Ring
              CustomPaint(
                size: Size(size, size),
                painter: _CalorieRingPainter(
                  progress: animatedProgress,
                  strokeWidth: strokeWidth,
                  trackColor: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.06),
                  progressColor: AppColors.primary,
                  isOverGoal: isOverGoal,
                ),
              ),

              // Center Content
              Padding(
                padding: EdgeInsets.all(strokeWidth * 1.4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      PersianDigits.toPersian(eatenKcal.round()),
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: isOverGoal
                                ? AppColors.accentTerracotta
                                : (isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.primaryDark),
                            height: 1.1,
                          ),
                    ),
                    Text(
                      AppStrings.kcalUnit,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: isDark
                                ? AppColors.textMutedDark
                                : AppColors.textSecondaryLight,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: isOverGoal
                            ? AppColors.accentLight
                            : (isDark ? Colors.white10 : AppColors.primaryLight),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isOverGoal
                            ? '+${PersianDigits.toPersian(overage.round())} مازاد'
                            : '${PersianDigits.toPersian(remaining.round())} مانده',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isOverGoal
                              ? AppColors.accentTerracotta
                              : AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CalorieRingPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Color trackColor;
  final Color progressColor;
  final bool isOverGoal;

  _CalorieRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.trackColor,
    required this.progressColor,
    required this.isOverGoal,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Track circle
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    // Progress arc (up to 1.0)
    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // Start at top (-90 degrees = -pi / 2)
    const startAngle = -math.pi / 2;
    final sweepAngle = math.min(progress, 1.0) * 2 * math.pi;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      progressPaint,
    );

    // If overage, draw overage arc starting from top over base circle
    if (progress > 1.0) {
      final overagePaint = Paint()
        ..color = AppColors.accentTerracotta
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      final overageAngle = (progress - 1.0) * 2 * math.pi;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        overageAngle,
        false,
        overagePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CalorieRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.isOverGoal != isOverGoal;
  }
}

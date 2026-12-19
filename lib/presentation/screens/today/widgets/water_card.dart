import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/presentation/state/feature_providers.dart';
import 'package:spoonful/presentation/state/meal_providers.dart';

/// Compact daily water/hydration tracker card for TodayScreen (F-10).
class WaterCard extends ConsumerWidget {
  const WaterCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isoDate = ref.watch(selectedIsoDateProvider);
    final waterAsync = ref.watch(waterForSelectedDateProvider);
    final water = waterAsync.valueOrNull;
    final glasses = water?.glasses ?? 0;
    final goal = water?.goalGlasses ?? 8;
    final totalMl = water?.totalMl ?? 0;
    final progress = water?.progress ?? 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.md,
          vertical: AppDimensions.sm,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.lightBlue.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                  ),
                  child: const Icon(
                    Icons.water_drop_rounded,
                    color: Colors.lightBlue,
                    size: 18,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'آب مصرفی امروز',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${PersianDigits.toPersian(glasses)} از ${PersianDigits.toPersian(goal)} لیوان (${PersianDigits.toPersian(totalMl)} میلی‌لیتر)',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton.outlined(
                  tooltip: 'کاهش یک لیوان',
                  iconSize: 18,
                  constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  padding: EdgeInsets.zero,
                  onPressed: glasses <= 0
                      ? null
                      : () {
                          ref
                              .read(wellnessRepositoryProvider)
                              .adjustWaterGlasses(isoDate, -1);
                        },
                  icon: const Icon(Icons.remove_rounded),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  tooltip: 'افزودن یک لیوان آب',
                  iconSize: 18,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.lightBlue,
                    foregroundColor: Colors.white,
                  ),
                  constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  padding: EdgeInsets.zero,
                  onPressed: () {
                    ref
                        .read(wellnessRepositoryProvider)
                        .adjustWaterGlasses(isoDate, 1);
                  },
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.xs),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: Colors.lightBlue.withValues(alpha: 0.14),
                valueColor: AlwaysStoppedAnimation(
                  glasses >= goal ? AppColors.success : Colors.lightBlue,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

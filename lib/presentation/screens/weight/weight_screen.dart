import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/settings_models.dart';
import 'package:spoonful/domain/models/weight_models.dart';
import 'package:spoonful/presentation/screens/settings/widgets/profile_editor_dialog.dart';
import 'package:spoonful/presentation/screens/weight/widgets/add_weight_sheet.dart';
import 'package:spoonful/presentation/screens/weight/widgets/body_measurements_sheet.dart';
import 'package:spoonful/presentation/screens/weight/widgets/weight_chart_card.dart';
import 'package:spoonful/presentation/state/settings_providers.dart';
import 'package:spoonful/presentation/state/weight_providers.dart';
import 'package:spoonful/presentation/widgets/hamster/hamster_mascot.dart';

class WeightScreen extends ConsumerWidget {
  const WeightScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final activeFilter = ref.watch(weightPeriodFilterProvider);
    final entriesAsync = ref.watch(weightEntriesStreamProvider);
    final historyAsync = ref.watch(weightHistoryStreamProvider);
    final stats = ref.watch(weightStatsProvider);
    final UserSettingsEntity settings = ref.watch(userSettingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.weightTracking),
        actions: [
          IconButton(
            tooltip: 'اندازه‌گیری سایز بدن',
            icon: const Icon(Icons.straighten_rounded),
            onPressed: () => BodyMeasurementsSheet.show(context),
          ),
          IconButton(
            tooltip: AppStrings.addWeight,
            icon: const Icon(Icons.add_rounded),
            onPressed: () => AddWeightSheet.show(
              context,
              initialWeight: stats.currentWeight,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => AddWeightSheet.show(
          context,
          initialWeight: stats.currentWeight,
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text(AppStrings.addWeight),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(weightEntriesStreamProvider);
          ref.invalidate(weightHistoryStreamProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppDimensions.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Celebration Banner when Goal is Reached
              if (stats.isGoalReached) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: AppDimensions.md),
                  padding: const EdgeInsets.all(AppDimensions.md),
                  decoration: BoxDecoration(
                    color: AppColors.primaryEmerald.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
                    border: Border.all(color: AppColors.primaryEmerald.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const HamsterMascot(
                        mood: HamsterMood.celebrating,
                        size: 56,
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'تبریک! به وزن هدفت رسیدی 🎉',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryEmerald,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'تلاش و پشتکارت نتیجه داد! برای تثبیت وزن به مسیر سالمت ادامه بده.',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // 1. Metric Summary Cards
              _buildStatsRow(context, stats, settings),
              const SizedBox(height: AppDimensions.md),

              // 2. Period Filter Chips
              _buildFilterChips(context, ref, activeFilter),
              const SizedBox(height: AppDimensions.md),

              // 3. Weight Chart Card
              entriesAsync.when(
                data: (entries) => WeightChartCard(
                  entries: entries,
                  goalWeight: settings.goalWeightKg,
                  onAddWeightPressed: () => AddWeightSheet.show(
                    context,
                    initialWeight: stats.currentWeight,
                  ),
                ),
                loading: () => const SizedBox(
                  height: 200,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (err, _) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.md),
                    child: Text('خطا در بارگذاری داده‌های وزن: $err'),
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              // 4. Weight History Log Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.history_rounded, size: 20),
                      const SizedBox(width: AppDimensions.xs),
                      Text(
                        'تاریخچه ثبت وزن',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  if (historyAsync.valueOrNull != null &&
                      historyAsync.valueOrNull!.isNotEmpty)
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
                        '${PersianDigits.format(historyAsync.valueOrNull!.length)} ثبت',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppDimensions.sm),

              // 5. Weight History Entries List
              historyAsync.when(
                data: (historyList) {
                  if (historyList.isEmpty) {
                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppDimensions.cardRadius),
                        side:
                            BorderSide(color: theme.colorScheme.outlineVariant),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(AppDimensions.xl),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const HamsterMascot(
                              mood: HamsterMood.hungry,
                              size: 85,
                              showSpeechBubble: false,
                            ),
                            const SizedBox(height: AppDimensions.md),
                            Text(
                              AppStrings.noWeightEntries,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: historyList.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppDimensions.xs),
                    itemBuilder: (context, index) {
                      final item = historyList[index];
                      return _buildHistoryItem(context, ref, item);
                    },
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

              // Extra bottom padding so FAB does not overlap content
              const SizedBox(height: 72),
            ],
          ),
        ),
      ),
    );
  }

  Color _getWeightChangeColor(
    BuildContext context,
    WeightStats stats,
    UserSettingsEntity settings,
  ) {
    if (stats.totalChange == null || stats.totalChange == 0) {
      return Theme.of(context).colorScheme.onSurfaceVariant;
    }

    final change = stats.totalChange!;
    final goal = settings.goalWeightKg;
    final start = stats.startWeight;

    if (goal != null && start != null) {
      if ((goal - start).abs() <= WeightStats.goalReachedToleranceKg) {
        // Maintenance goal: staying within tolerance is green
        return change.abs() <= WeightStats.goalReachedToleranceKg
            ? AppColors.primaryEmerald
            : Colors.orange;
      } else if (goal > start) {
        // Weight gain goal: gaining weight is green
        return change > 0 ? AppColors.primaryEmerald : Colors.orange;
      } else {
        // Weight loss goal: losing weight is green
        return change < 0 ? AppColors.primaryEmerald : Colors.orange;
      }
    }

    // Default when no goal is set: weight loss is green
    return change < 0 ? AppColors.primaryEmerald : Colors.orange;
  }

  Widget _buildStatsRow(
    BuildContext context,
    WeightStats stats,
    UserSettingsEntity settings,
  ) {
    final theme = Theme.of(context);
    final goalWeight = settings.goalWeightKg;
    final changeColor = _getWeightChangeColor(context, stats, settings);

    return Row(
      children: [
        // Current weight card
        Expanded(
          child: _buildMiniStatCard(
            context: context,
            title: AppStrings.currentWeight,
            value: stats.currentWeight != null
                ? PersianDigits.formatWeight(stats.currentWeight!)
                : '—',
            subtitle: stats.count > 0 ? 'آخرین ثبت' : 'بدون داده',
            icon: Icons.speed_rounded,
            iconColor: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(width: 6),

        // Goal weight card
        Expanded(
          child: _buildMiniStatCard(
            context: context,
            title: AppStrings.goalWeight,
            value: goalWeight != null
                ? PersianDigits.formatWeight(goalWeight)
                : 'تعیین نشده',
            subtitle: stats.remainingToGoal != null
                ? (stats.remainingToGoal!.abs() <= WeightStats.goalReachedToleranceKg
                    ? 'به هدف رسیدی! 🎉'
                    : stats.remainingToGoal! > 0
                        ? '${PersianDigits.formatWeightNumber(stats.remainingToGoal!)} ک‌گ تا هدف'
                        : '${PersianDigits.formatWeightNumber(stats.remainingToGoal!.abs())} ک‌گ کمتر از هدف')
                : 'کلیک برای تعیین',
            icon: Icons.flag_rounded,
            iconColor: Colors.teal,
            onTap: () => ProfileEditorDialog.show(context, settings),
          ),
        ),
        const SizedBox(width: 6),

        // Change card
        Expanded(
          child: _buildMiniStatCard(
            context: context,
            title: AppStrings.weightChangeTotal,
            value: stats.totalChange != null
                ? '${stats.totalChange! > 0 ? '+' : ''}${PersianDigits.formatWeight(stats.totalChange!)}'
                : '—',
            subtitle: stats.change7Days != null
                ? '۷ روز: ${stats.change7Days! > 0 ? '+' : ''}${PersianDigits.formatWeightNumber(stats.change7Days!)}'
                : 'روند کلی',
            icon: stats.totalChange == null || stats.totalChange == 0
                ? Icons.remove_rounded
                : (stats.totalChange! < 0
                    ? Icons.trending_down_rounded
                    : Icons.trending_up_rounded),
            iconColor: changeColor,
          ),
        ),
      ],
    );
  }

  Widget _buildMiniStatCard({
    required BuildContext context,
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      child: Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          side: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppDimensions.sm,
            horizontal: 4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: iconColor),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  title,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 10,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips(
    BuildContext context,
    WidgetRef ref,
    WeightPeriodFilter activeFilter,
  ) {
    return SegmentedButton<WeightPeriodFilter>(
      segments: WeightPeriodFilter.values
          .map(
            (filter) => ButtonSegment<WeightPeriodFilter>(
              value: filter,
              label: Text(filter.label),
            ),
          )
          .toList(),
      selected: {activeFilter},
      onSelectionChanged: (newSelection) {
        ref.read(weightPeriodFilterProvider.notifier).state =
            newSelection.first;
      },
    );
  }

  Widget _buildHistoryItem(
    BuildContext context,
    WidgetRef ref,
    WeightEntryEntity item,
  ) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.cardRadiusSm),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.md,
          vertical: 2,
        ),
        leading: CircleAvatar(
          backgroundColor:
              AppColors.primaryContainerLight.withValues(alpha: 0.7),
          radius: 18,
          child: const Icon(
            Icons.scale_rounded,
            size: 18,
            color: AppColors.primaryDark,
          ),
        ),
        title: Row(
          children: [
            Text(
              item.formattedDate,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            if (item.note != null && item.note!.isNotEmpty) ...[
              const SizedBox(width: AppDimensions.sm),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    item.note!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(
          item.formattedShortDate,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              item.formattedWeight,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: AppDimensions.xs),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 20),
              color: theme.colorScheme.error,
              tooltip: AppStrings.delete,
              onPressed: () async {
                final repo = ref.read(weightRepositoryProvider);
                await repo.deleteWeightEntry(item.id);

                if (context.mounted) {
                  ScaffoldMessenger.of(context).clearSnackBars();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'وزن ${item.formattedDate} حذف شد.',
                      ),
                      action: SnackBarAction(
                        label: 'بازگردانی',
                        onPressed: () {
                          repo.restoreWeightEntry(item);
                        },
                      ),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

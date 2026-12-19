import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';
import 'package:spoonful/domain/services/backup_restore_service.dart';
import 'package:spoonful/presentation/state/feature_providers.dart';
import 'package:spoonful/presentation/state/food_providers.dart';
import 'package:spoonful/presentation/state/history_providers.dart';
import 'package:spoonful/presentation/state/meal_providers.dart';
import 'package:spoonful/presentation/state/settings_providers.dart';
import 'package:spoonful/presentation/state/theme_provider.dart';
import 'package:spoonful/presentation/state/weight_providers.dart';

class BackupRestoreDialog extends ConsumerWidget {
  const BackupRestoreDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      builder: (ctx) => const BackupRestoreDialog(),
    );
  }

  Future<void> _handleBackup(BuildContext context, WidgetRef ref) async {
    final db = ref.read(databaseProvider);
    final service = BackupRestoreService(db);

    try {
      final result = await service.createBackup();
      if (context.mounted && result != null) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result == 'shared'
                  ? 'فایل پشتیبان پایگاه داده با موفقیت به اشتراک گذاشته شد.'
                  : 'فایل پشتیبان با موفقیت در مسیر زیر ذخیره شد:\n$result',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا در ایجاد فایل پشتیبان: $e'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.red.shade800,
          ),
        );
      }
    }
  }

  void _invalidateAllDataProviders(WidgetRef ref) {
    ref.invalidate(databaseProvider);
    ref.invalidate(databaseInitProvider);
    ref.invalidate(foodRepositoryProvider);
    ref.invalidate(foodsListProvider);
    ref.invalidate(recentFoodsProvider);
    ref.invalidate(customFoodsListProvider);
    ref.invalidate(mealRepositoryProvider);
    ref.invalidate(mealsForSelectedDateProvider);
    ref.invalidate(mealTitleSuggestionsProvider);
    ref.invalidate(templateRepositoryProvider);
    ref.invalidate(mealTemplatesStreamProvider);
    ref.invalidate(wellnessRepositoryProvider);
    ref.invalidate(waterForSelectedDateProvider);
    ref.invalidate(bodyMeasurementsStreamProvider);
    ref.invalidate(historyMonthDaysStreamProvider);
    ref.invalidate(historySelectedDateMealsProvider);
    ref.invalidate(weeklyInsightsProvider);
    ref.invalidate(settingsRepositoryProvider);
    ref.invalidate(userSettingsStreamProvider);
    ref.invalidate(themeModeProvider);
    ref.invalidate(weightRepositoryProvider);
    ref.invalidate(weightEntriesStreamProvider);
    ref.invalidate(weightHistoryStreamProvider);
  }

  Future<void> _handleExportJson(BuildContext context, WidgetRef ref) async {
    try {
      final result = await ref.read(jsonBackupServiceProvider).exportAndSaveJson();
      if (context.mounted && result != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result == 'shared'
                  ? 'فایل پشتیبان JSON با موفقیت به اشتراک گذاشته شد.'
                  : 'فایل پشتیبان JSON ذخیره شد:\n$result',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطا در خروجی JSON: $e')),
        );
      }
    }
  }

  Future<void> _handleImportJson(BuildContext context, WidgetRef ref) async {
    final result = await ref.read(jsonBackupServiceProvider).pickAndImportJson();
    if (!context.mounted) return;
    if (result.success) {
      _invalidateAllDataProviders(ref);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('اطلاعات از فایل JSON با موفقیت بازیابی شد.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else if (!result.cancelled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage ?? 'خطا در بازیابی JSON'),
          backgroundColor: Colors.red.shade800,
        ),
      );
    }
  }

  Future<void> _handleRestore(BuildContext context, WidgetRef ref) async {
    // Show confirmation dialog first
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange),
            SizedBox(width: AppDimensions.sm),
            Text('تأیید بازیابی اطلاعات'),
          ],
        ),
        content: const Text(
          'آیا از بازیابی اطلاعات اطمینان دارید؟ با انتخاب فایل پشتیبان، تمامی اطلاعات فعلی برنامه جایگزین خواهند شد.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.orange.shade800),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('بله، بازیابی کن'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final db = ref.read(databaseProvider);
    final service = BackupRestoreService(db);

    final result = await service.restoreBackup();
    if (context.mounted) {
      if (result.success) {
        _invalidateAllDataProviders(ref);

        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('اطلاعات با موفقیت بازیابی شد.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else if (!result.cancelled) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.errorMessage ?? 'عملیات بازیابی با خطا مواجه شد.'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.red.shade800,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final lastAuto = ref.watch(userSettingsProvider).lastAutoBackupAt;
    final lastAutoLabel = lastAuto != null
        ? 'آخرین پشتیبان خودکار هفتگی: ${JalaliUtils.formatShortDate(JalaliUtils.fromDateTime(lastAuto))}'
        : 'پشتیبان‌گیری خودکار هفتگی فعال است (نگهداری ۴ نسخه آخر).';

    return AlertDialog(
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppDimensions.xs),
            decoration: BoxDecoration(
              color: AppColors.primaryContainerLight.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
            ),
            child: const Icon(
              Icons.storage_rounded,
              color: AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: AppDimensions.sm),
          Expanded(
            child: Text(
              AppStrings.backupAndRestore,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          Text(
            'تمام اطلاعات تغذیه، غذاها، وزن و اهداف شما به صورت کاملاً آفلاین در این دستگاه نگهداری می‌شود. می‌توانید در هر زمان نسخه پشتیبان تهیه نمایید.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppDimensions.lg),

          // Create Backup Button
          FilledButton.icon(
            onPressed: () => _handleBackup(context, ref),
            icon: const Icon(Icons.cloud_upload_outlined),
            label: const Text(AppStrings.createBackup),
          ),
          const SizedBox(height: AppDimensions.sm),

          // Restore Backup Button
          OutlinedButton.icon(
            onPressed: () => _handleRestore(context, ref),
            icon: const Icon(Icons.cloud_download_outlined),
            label: const Text(AppStrings.restoreBackup),
          ),
          const Divider(height: AppDimensions.lg),

          // JSON Export / Import (F-02)
          FilledButton.tonalIcon(
            onPressed: () => _handleExportJson(context, ref),
            icon: const Icon(Icons.data_object_rounded),
            label: const Text('خروجی کامل JSON'),
          ),
          const SizedBox(height: AppDimensions.xs),
          OutlinedButton.icon(
            onPressed: () => _handleImportJson(context, ref),
            icon: const Icon(Icons.file_upload_outlined),
            label: const Text('بازیابی از فایل JSON'),
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(
            lastAutoLabel,
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.close),
        ),
      ],
    );
  }
}

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_constants.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/settings_models.dart';
import 'package:spoonful/presentation/screens/onboarding/tdee_calculator_screen.dart';
import 'package:spoonful/presentation/screens/settings/widgets/ai_export_dialog.dart';
import 'package:spoonful/presentation/screens/settings/widgets/backup_restore_dialog.dart';
import 'package:spoonful/presentation/screens/settings/widgets/goals_editor_dialog.dart';
import 'package:spoonful/presentation/screens/settings/widgets/profile_editor_dialog.dart';
import 'package:spoonful/presentation/common/app_shortcuts.dart';
import 'package:spoonful/presentation/state/settings_providers.dart';
import 'package:spoonful/presentation/state/theme_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeMode = ref.watch(themeModeProvider);
    final settings = ref.watch(userSettingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.navSettings),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppDimensions.lg),
        children: [
          // 1. Nutrition Goals Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.flag_rounded, color: AppColors.primary),
                          const SizedBox(width: AppDimensions.sm),
                          Text(
                            AppStrings.nutritionGoals,
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ],
                      ),
                      TextButton.icon(
                        onPressed: () => GoalsEditorDialog.show(context, settings),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text(AppStrings.edit),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                        ),
                        child: Text(
                          settings.hasGoals
                              ? '${PersianDigits.formatCalories(settings.dailyKcalGoal!)} کیلوکالری روزانه'
                              : 'هنوز تعیین نشده',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _buildMacroChip(
                        label: AppStrings.protein,
                        value: settings.formattedProteinGoal ?? '—',
                        color: AppColors.protein,
                        bgColor: isDark ? const Color(0xFF23253A) : AppColors.proteinLight,
                      ),
                      _buildMacroChip(
                        label: AppStrings.carbs,
                        value: settings.formattedCarbsGoal ?? '—',
                        color: AppColors.carbs,
                        bgColor: isDark ? const Color(0xFF332B18) : AppColors.carbsLight,
                      ),
                      _buildMacroChip(
                        label: AppStrings.fat,
                        value: settings.formattedFatGoal ?? '—',
                        color: AppColors.fat,
                        bgColor: isDark ? const Color(0xFF351F26) : AppColors.fatLight,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.md),

          // 1.5 TDEE Smart Goal Calculator (F-01)
          Card(
            child: ListTile(
              leading: const Icon(Icons.calculate_rounded, color: AppColors.primary),
              title: const Text(
                'محاسبه‌گر هوشمند کالری (TDEE)',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'محاسبه علمی کالری و ماکرو بر اساس قد، وزن، سن و فعالیت',
                style: TextStyle(fontSize: 12),
              ),
              trailing: const Icon(
                Icons.chevron_left_rounded,
                textDirection: TextDirection.ltr,
              ),
              onTap: () => TdeeCalculatorScreen.show(context),
            ),
          ),
          const SizedBox(height: AppDimensions.md),

          // 2. Personal Profile Card
          Card(
            child: ListTile(
              leading: const Icon(Icons.person_outline_rounded, color: AppColors.secondary),
              title: const Text(
                AppStrings.userProfile,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                _formatProfileSubtitle(settings),
                style: const TextStyle(fontSize: 12),
              ),
              trailing: const Icon(
                Icons.chevron_left_rounded,
                textDirection: TextDirection.ltr,
              ),
              onTap: () => ProfileEditorDialog.show(context, settings),
            ),
          ),
          const SizedBox(height: AppDimensions.md),

          // 3. Custom Foods Management Tile
          Card(
            child: ListTile(
              leading: const Icon(Icons.restaurant_rounded, color: AppColors.accent),
              title: const Text(
                'مدیریت خوراکی‌های من',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'افزودن و ویرایش خوراکی‌های محلی با واحدهای دلخواه',
                style: TextStyle(fontSize: 12),
              ),
              trailing: const Icon(
                Icons.chevron_left_rounded,
                textDirection: TextDirection.ltr,
              ),
              onTap: () => context.push('/foods/custom'),
            ),
          ),
          const SizedBox(height: AppDimensions.md),

          // 4. Theme Selector Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.palette_outlined, color: AppColors.primary),
                      const SizedBox(width: AppDimensions.sm),
                      Text(
                        AppStrings.theme,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.md),
                  SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    style: ButtonStyle(
                      backgroundColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.selected)) {
                          return AppColors.primaryLight;
                        }
                        return Colors.transparent;
                      }),
                      foregroundColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.selected)) {
                          return AppColors.primaryDark;
                        }
                        return Theme.of(context).colorScheme.onSurface;
                      }),
                      side: WidgetStateProperty.all(
                        BorderSide(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                      ),
                    ),
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('سیستم', maxLines: 1),
                        icon: Icon(Icons.brightness_auto_rounded, size: 18),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('روشن', maxLines: 1),
                        icon: Icon(Icons.light_mode_rounded, size: 18),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('تیره', maxLines: 1),
                        icon: Icon(Icons.dark_mode_rounded, size: 18),
                      ),
                    ],
                    selected: {themeMode},
                    onSelectionChanged: (newSelection) {
                      ref.read(themeModeProvider.notifier).setThemeMode(newSelection.first);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.md),

          // 5. Default Spoon Setting Card
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppDimensions.lg, vertical: AppDimensions.sm),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.soup_kitchen_rounded, color: AppColors.primary),
                      SizedBox(width: AppDimensions.sm),
                      Text(
                        AppStrings.defaultSpoon,
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  DropdownButton<String>(
                    value: settings.defaultSpoonKind,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(
                        value: 'tablespoon',
                        child: Text(AppStrings.unitTablespoon),
                      ),
                      DropdownMenuItem(
                        value: 'teaspoon',
                        child: Text(AppStrings.unitTeaspoon),
                      ),
                      DropdownMenuItem(
                        value: 'servingSpoon',
                        child: Text(AppStrings.unitServingSpoon),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        ref.read(settingsRepositoryProvider).updateDefaultSpoon(val);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.md),

          // 5.5 Local Reminders Preferences (F-11, opt-in)
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.notifications_outlined, color: AppColors.primary),
              title: const Text(
                'یادآوری ملایم ثبت وعده',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                'ذخیره زمان‌های یادآوری (${PersianDigits.toPersian(settings.reminderTime1)} و ${PersianDigits.toPersian(settings.reminderTime2)}) — بدون فشار یا سرزنش',
                style: const TextStyle(fontSize: 12),
              ),
              value: settings.remindersEnabled,
              onChanged: (enabled) {
                ref.read(settingsRepositoryProvider).updateReminders(enabled: enabled);
              },
            ),
          ),
          const SizedBox(height: AppDimensions.md),

          // 6. AI Export Card
          Card(
            child: InkWell(
              onTap: () => AiExportDialog.show(context),
              borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.lg),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppDimensions.sm),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainerLight.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.exportForAI,
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppStrings.exportDescription,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_left_rounded,
                      textDirection: TextDirection.ltr,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.md),

          // 7. Backup & Restore Card
          Card(
            child: InkWell(
              onTap: () => BackupRestoreDialog.show(context),
              borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.lg),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppDimensions.sm),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                      ),
                      child: Icon(
                        Icons.storage_rounded,
                        color: Colors.blue.shade700,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.backupAndRestore,
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'ایجاد فایل پشتیبان یا بازیابی داده‌ها از نسخه پشتیبان',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_left_rounded,
                      textDirection: TextDirection.ltr,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.md),

          // 7.5 Keyboard Shortcuts Card (Desktop only)
          if (!kIsWeb &&
              (Platform.isWindows || Platform.isMacOS || Platform.isLinux)) ...[
            Card(
              child: InkWell(
                onTap: () => AppShortcuts.showHelpDialog(context),
                borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.lg),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppDimensions.sm),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                        ),
                        child: Icon(
                          Icons.keyboard_rounded,
                          color: Colors.amber.shade800,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'کلیدهای میانبر کیبورد (دسکتاپ)',
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'مشاهده کلیدهای میانبر سریع برای کنترل برنامه در کامپیوتر',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_left_rounded,
                        textDirection: TextDirection.ltr,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.lg),
          ],

          // 8. About Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text('🥄', style: TextStyle(fontSize: 20)),
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Text(
                        '${AppStrings.appName} — نسخه ${PersianDigits.toPersian(AppConstants.appVersion)}',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Text(
                    AppStrings.aboutText,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppDimensions.xs),
                  Text(
                    'منبع بخشی از پایگاه داده غذاها: Fig Fit (figfit.ir) تحت مجوز CC BY-NC-SA 4.0.',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _formatProfileSubtitle(UserSettingsEntity settings) {
    final parts = <String>[];
    if (settings.userName != null && settings.userName!.isNotEmpty) {
      parts.add(settings.userName!);
    }
    if (settings.userAge != null) {
      parts.add('${PersianDigits.toPersian(settings.userAge)} سال');
    }
    if (settings.goalWeightKg != null) {
      parts.add('هدف: ${PersianDigits.formatQuantity(settings.goalWeightKg!)} ک‌گ');
    }
    if (parts.isEmpty) {
      return 'تنظیم نام، سن، جنسیت، قد و وزن هدف';
    }
    return parts.join(' • ');
  }

  static Widget _buildMacroChip({
    required String label,
    required String value,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

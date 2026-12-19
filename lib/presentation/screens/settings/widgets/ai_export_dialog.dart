import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/domain/models/meal_models.dart';
import 'package:spoonful/domain/models/weight_models.dart';
import 'package:spoonful/domain/services/ai_prompt_service.dart';
import 'package:spoonful/domain/services/csv_export_service.dart';
import 'package:spoonful/presentation/state/meal_providers.dart';
import 'package:spoonful/presentation/state/settings_providers.dart';
import 'package:spoonful/presentation/state/weight_providers.dart';

class AiExportDialog extends ConsumerStatefulWidget {
  const AiExportDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const AiExportDialog(),
    );
  }

  @override
  ConsumerState<AiExportDialog> createState() => _AiExportDialogState();
}

class _AiExportDialogState extends ConsumerState<AiExportDialog> {
  ExportPeriod _period = ExportPeriod.last7Days;
  String? _selectedPrompt;
  bool _isExportingCsv = false;
  bool _showPreview = false;
  Future<String>? _previewFuture;

  Future<List<MealEntity>> _fetchMealsForPeriod() async {
    final mealRepo = ref.read(mealRepositoryProvider);
    final startIso = CsvExportService.getStartDateIso(_period);
    final now = DateTime.now();
    final endIso =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    if (startIso != null) {
      return await mealRepo.getMealsForDateRange(startIso, endIso);
    } else {
      return await mealRepo.getAllMeals();
    }
  }

  Future<String> _buildPreviewPrompt() async {
    final settings = ref.read(userSettingsProvider);
    final meals = await _fetchMealsForPeriod();
    final weights = await _fetchWeightsForPeriod();
    return AiPromptService.generatePromptMarkdown(
      settings: settings,
      meals: meals,
      weightEntries: weights,
      period: _period,
      customQuestion: _selectedPrompt,
    );
  }

  void _refreshPreviewIfVisible() {
    if (_showPreview) {
      _previewFuture = _buildPreviewPrompt();
    }
  }

  Future<List<WeightEntryEntity>> _fetchWeightsForPeriod() async {
    final weightRepo = ref.read(weightRepositoryProvider);
    WeightPeriodFilter weightFilter;
    switch (_period) {
      case ExportPeriod.last7Days:
        weightFilter = WeightPeriodFilter.sevenDays;
        break;
      case ExportPeriod.last30Days:
        weightFilter = WeightPeriodFilter.thirtyDays;
        break;
      case ExportPeriod.allTime:
        weightFilter = WeightPeriodFilter.allTime;
        break;
    }
    return await weightRepo.getWeightEntries(filter: weightFilter);
  }

  Future<void> _copyPrompt() async {
    final settings = ref.read(userSettingsProvider);
    final meals = await _fetchMealsForPeriod();
    final weights = await _fetchWeightsForPeriod();

    final prompt = AiPromptService.generatePromptMarkdown(
      settings: settings,
      meals: meals,
      weightEntries: weights,
      period: _period,
      customQuestion: _selectedPrompt,
    );

    await Clipboard.setData(ClipboardData(text: prompt));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(AppStrings.copiedToClipboard),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _exportCsvs() async {
    setState(() => _isExportingCsv = true);
    try {
      final settings = ref.read(userSettingsProvider);
      final meals = await _fetchMealsForPeriod();
      final weights = await _fetchWeightsForPeriod();

      final result = await CsvExportService.exportAndSaveCsvFiles(
        meals: meals,
        weightEntries: weights,
        dailyKcalGoal: settings.dailyKcalGoal,
      );

      if (mounted && result != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result == 'shared'
                  ? 'فایل‌های CSV با موفقیت به اشتراک گذاشته شد.'
                  : 'فایل‌های CSV در پوشه انتخاب‌شده ذخیره شدند.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا در ذخیره فایل‌ها: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExportingCsv = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + AppDimensions.lg,
        left: AppDimensions.lg,
        right: AppDimensions.lg,
        top: AppDimensions.lg,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDimensions.cardRadiusLg),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppDimensions.md),
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header
            Row(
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
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'خروجی اطلاعات تغذیه و وزن برای هوش مصنوعی و اکسل',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),

            // Period Filter
            Text(
              AppStrings.exportPeriod,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppDimensions.xs),
            SegmentedButton<ExportPeriod>(
              segments: ExportPeriod.values
                  .map(
                    (p) => ButtonSegment<ExportPeriod>(
                      value: p,
                      label: Text(p.label),
                    ),
                  )
                  .toList(),
              selected: {_period},
              onSelectionChanged: (newSel) {
                setState(() {
                  _period = newSel.first;
                  _refreshPreviewIfVisible();
                });
              },
            ),
            const SizedBox(height: AppDimensions.lg),

            // Primary Action 1: Copy AI Prompt
            FilledButton.icon(
              onPressed: _copyPrompt,
              icon: const Icon(Icons.copy_rounded),
              label: const Text(AppStrings.copyForAI),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
            const SizedBox(height: AppDimensions.sm),

            // Primary Action 2: Download CSVs
            OutlinedButton.icon(
              onPressed: _isExportingCsv ? null : _exportCsvs,
              icon: _isExportingCsv
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.file_download_outlined),
              label: const Text(AppStrings.exportCsv),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            // Sample Questions Chips
            Text(
              AppStrings.samplePrompts,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppDimensions.xs),
            Wrap(
              spacing: AppDimensions.xs,
              runSpacing: AppDimensions.xs,
              children: AiPromptService.samplePrompts.map((question) {
                final isSelected = _selectedPrompt == question;
                return FilterChip(
                  label: Text(
                    question,
                    style: const TextStyle(fontSize: 11),
                  ),
                  selected: isSelected,
                  onSelected: (sel) {
                    setState(() {
                      _selectedPrompt = sel ? question : null;
                      _refreshPreviewIfVisible();
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: AppDimensions.md),

            // Toggle Prompt Preview
            TextButton.icon(
              onPressed: () => setState(() {
                _showPreview = !_showPreview;
                if (_showPreview) {
                  _previewFuture = _buildPreviewPrompt();
                } else {
                  _previewFuture = null;
                }
              }),
              icon: Icon(
                _showPreview
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 16,
              ),
              label: Text(
                _showPreview ? 'بستن پیش‌نمایش' : 'مشاهده پیش‌نمایش متن ارسالی',
              ),
            ),

            if (_showPreview && _previewFuture != null) ...[
              const SizedBox(height: AppDimensions.xs),
              FutureBuilder<String>(
                future: _previewFuture,
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return Container(
                    constraints: const BoxConstraints(maxHeight: 200),
                    padding: const EdgeInsets.all(AppDimensions.md),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.5),
                      borderRadius:
                          BorderRadius.circular(AppDimensions.cardRadiusSm),
                      border: Border.all(color: theme.colorScheme.outlineVariant),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        snapshot.data!,
                        style: const TextStyle(
                          fontSize: 11,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

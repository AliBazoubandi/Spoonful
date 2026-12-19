import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/settings_models.dart';
import 'package:spoonful/presentation/state/settings_providers.dart';

/// Modal dialog for editing daily calorie and macronutrient targets.
class GoalsEditorDialog extends ConsumerStatefulWidget {
  final UserSettingsEntity settings;

  const GoalsEditorDialog({
    super.key,
    required this.settings,
  });

  static Future<bool?> show(BuildContext context, UserSettingsEntity settings) {
    return showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: GoalsEditorDialog(settings: settings),
      ),
    );
  }

  @override
  ConsumerState<GoalsEditorDialog> createState() => _GoalsEditorDialogState();
}

class _GoalsEditorDialogState extends ConsumerState<GoalsEditorDialog> {
  late final TextEditingController _kcalController;
  late final TextEditingController _proteinController;
  late final TextEditingController _carbsController;
  late final TextEditingController _fatController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _kcalController = TextEditingController(
      text: widget.settings.dailyKcalGoal != null
          ? PersianDigits.formatQuantity(widget.settings.dailyKcalGoal!)
          : '2000',
    );
    _proteinController = TextEditingController(
      text: widget.settings.proteinGoalG != null
          ? PersianDigits.formatQuantity(widget.settings.proteinGoalG!)
          : '120',
    );
    _carbsController = TextEditingController(
      text: widget.settings.carbsGoalG != null
          ? PersianDigits.formatQuantity(widget.settings.carbsGoalG!)
          : '200',
    );
    _fatController = TextEditingController(
      text: widget.settings.fatGoalG != null
          ? PersianDigits.formatQuantity(widget.settings.fatGoalG!)
          : '65',
    );
  }

  @override
  void dispose() {
    _kcalController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  double get _estimatedKcalFromMacros {
    final p = PersianDigits.parsePersianDouble(_proteinController.text) ?? 0.0;
    final c = PersianDigits.parsePersianDouble(_carbsController.text) ?? 0.0;
    final f = PersianDigits.parsePersianDouble(_fatController.text) ?? 0.0;
    return (p * 4) + (c * 4) + (f * 9);
  }

  void _applyPreset({
    required double kcal,
    required double protein,
    required double carbs,
    required double fat,
  }) {
    setState(() {
      _kcalController.text = PersianDigits.formatQuantity(kcal);
      _proteinController.text = PersianDigits.formatQuantity(protein);
      _carbsController.text = PersianDigits.formatQuantity(carbs);
      _fatController.text = PersianDigits.formatQuantity(fat);
    });
  }

  void _autoMatchKcal() {
    final est = _estimatedKcalFromMacros;
    if (est > 0) {
      setState(() {
        _kcalController.text = PersianDigits.formatQuantity(est.roundToDouble());
      });
    }
  }

  Future<void> _submit() async {
    final kcal = PersianDigits.parsePersianDouble(_kcalController.text);
    final protein = PersianDigits.parsePersianDouble(_proteinController.text);
    final carbs = PersianDigits.parsePersianDouble(_carbsController.text);
    final fat = PersianDigits.parsePersianDouble(_fatController.text);

    if (kcal == null || kcal <= 0) return;
    if ((protein != null && protein < 0) ||
        (carbs != null && carbs < 0) ||
        (fat != null && fat < 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('مقادیر ماکرو نمی‌تواند منفی باشد.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await ref.read(settingsRepositoryProvider).updateGoals(
            dailyKcalGoal: kcal,
            proteinGoalG: protein ?? widget.settings.proteinGoalG,
            carbsGoalG: carbs ?? widget.settings.carbsGoalG,
            fatGoalG: fat ?? widget.settings.fatGoalG,
          );
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final estKcal = _estimatedKcalFromMacros;

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.flag_rounded, color: AppColors.primary),
          SizedBox(width: AppDimensions.sm),
          Text(AppStrings.nutritionGoals, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Presets row
            Text(
              'الگوهای سریع پیشنهادی:',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: AppDimensions.xs),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ActionChip(
                  label: const Text('کاهش وزن'),
                  onPressed: () => _applyPreset(
                    kcal: 1600,
                    protein: 130,
                    carbs: 140,
                    fat: 55,
                  ),
                ),
                ActionChip(
                  label: const Text('تثبیت وزن'),
                  onPressed: () => _applyPreset(
                    kcal: 2000,
                    protein: 120,
                    carbs: 220,
                    fat: 65,
                  ),
                ),
                ActionChip(
                  label: const Text('عضله‌سازی'),
                  onPressed: () => _applyPreset(
                    kcal: 2500,
                    protein: 160,
                    carbs: 280,
                    fat: 75,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),

            // Daily Kcal input
            TextField(
              controller: _kcalController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'هدف کالری روزانه *',
                suffixText: AppStrings.kcalUnit,
                prefixIcon: Icon(Icons.local_fire_department_rounded, color: AppColors.primary),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppDimensions.md),

            // Protein input
            TextField(
              controller: _proteinController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'هدف پروتئین روزانه',
                suffixText: AppStrings.gramUnit,
                prefixIcon: Icon(Icons.fitness_center_rounded, color: AppColors.protein),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppDimensions.sm),

            // Carbs input
            TextField(
              controller: _carbsController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'هدف کربوهیدرات روزانه',
                suffixText: AppStrings.gramUnit,
                prefixIcon: Icon(Icons.grain_rounded, color: AppColors.carbs),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppDimensions.sm),

            // Fat input
            TextField(
              controller: _fatController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'هدف چربی روزانه',
                suffixText: AppStrings.gramUnit,
                prefixIcon: Icon(Icons.water_drop_rounded, color: AppColors.fat),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppDimensions.md),

            // Real-time macro calculator helper
            Container(
              padding: const EdgeInsets.all(AppDimensions.sm),
              decoration: BoxDecoration(
                color: isDark ? Colors.white10 : AppColors.primaryLight.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calculate_outlined, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        'مجموع کالری از ماکروها: ${PersianDigits.formatCalories(estKcal)}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  InkWell(
                    onTap: _autoMatchKcal,
                    child: Text(
                      'کلیک کنید تا هدف کالری بر اساس ماکروها تنظیم شود.',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: _isLoading ? null : _submit,
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text(AppStrings.save),
        ),
      ],
    );
  }
}

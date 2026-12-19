import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/services/tdee_calculator.dart';
import 'package:spoonful/presentation/state/settings_providers.dart';
import 'package:spoonful/presentation/state/weight_providers.dart';

/// Guided 3-step Mifflin-St Jeor calorie & macro goal calculator (F-01).
class TdeeCalculatorScreen extends ConsumerStatefulWidget {
  const TdeeCalculatorScreen({super.key});

  static Future<bool?> show(BuildContext context) {
    return Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const TdeeCalculatorScreen()),
    );
  }

  @override
  ConsumerState<TdeeCalculatorScreen> createState() =>
      _TdeeCalculatorScreenState();
}

class _TdeeCalculatorScreenState extends ConsumerState<TdeeCalculatorScreen> {
  int _step = 0;
  final _nameController = TextEditingController();
  final _ageController = TextEditingController(text: '۲۸');
  final _heightController = TextEditingController(text: '۱۷۰');
  final _weightController = TextEditingController(text: '۷۰');
  final _goalWeightController = TextEditingController();
  String _sex = 'male';
  ActivityLevel _activity = ActivityLevel.lightlyActive;
  GoalDirection _direction = GoalDirection.lose;
  double _rate = 0.5;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(userSettingsProvider);
    if (settings.userName != null) _nameController.text = settings.userName!;
    if (settings.userAge != null) {
      _ageController.text = PersianDigits.toPersian(settings.userAge!);
    }
    if (settings.userHeightCm != null) {
      _heightController.text =
          PersianDigits.formatQuantity(settings.userHeightCm!);
    }
    if (settings.goalWeightKg != null) {
      _goalWeightController.text =
          PersianDigits.formatQuantity(settings.goalWeightKg!);
    }
    if (settings.userSex != null) _sex = settings.userSex!;
    if (settings.activityLevel != null) {
      _activity = ActivityLevel.fromString(settings.activityLevel);
    }
    if (settings.goalRateKgPerWeek != null) {
      _rate = settings.goalRateKgPerWeek!.clamp(0.25, 0.75);
    }
    final latestWeight = ref.read(weightStatsProvider).currentWeight;
    if (latestWeight != null && latestWeight > 0) {
      _weightController.text = PersianDigits.formatWeightNumber(latestWeight);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _goalWeightController.dispose();
    super.dispose();
  }

  TdeeResult? _computeResult() {
    final age = PersianDigits.parseInt(_ageController.text);
    final height = PersianDigits.parseDouble(_heightController.text);
    final weight = PersianDigits.parseDouble(_weightController.text);
    if (age == null ||
        age < 12 ||
        age > 110 ||
        height == null ||
        height < 100 ||
        height > 250 ||
        weight == null ||
        weight < 25 ||
        weight > 300) {
      return null;
    }
    return TdeeCalculator.calculate(
      weightKg: weight,
      heightCm: height,
      ageYears: age,
      sex: _sex,
      activityLevel: _activity,
      direction: _direction,
      rateKgPerWeek: _direction == GoalDirection.maintain ? 0.0 : _rate,
    );
  }

  Future<void> _save(TdeeResult result) async {
    setState(() => _saving = true);
    try {
      final age = PersianDigits.parseInt(_ageController.text);
      final height = PersianDigits.parseDouble(_heightController.text);
      final weight = PersianDigits.parseDouble(_weightController.text);
      final goalWeight = PersianDigits.parseDouble(_goalWeightController.text);
      final name = _nameController.text.trim();

      await ref.read(settingsRepositoryProvider).updateOnboardingResult(
            dailyKcalGoal: result.targetKcal,
            proteinGoalG: result.proteinG,
            carbsGoalG: result.carbsG,
            fatGoalG: result.fatG,
            userName: name.isEmpty ? null : name,
            userAge: age,
            userSex: _sex,
            userHeightCm: height,
            goalWeightKg: goalWeight,
            activityLevel: _activity.name,
            goalRateKgPerWeek: _direction == GoalDirection.maintain ? 0.0 : _rate,
          );

      if (weight != null && weight >= 25 && weight <= 300) {
        final todayIso = JalaliUtils.toIsoDateFromJalali(JalaliUtils.now());
        await ref.read(weightRepositoryProvider).upsertWeightEntry(
              date: todayIso,
              weightKg: weight,
            );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اهداف روزانه با موفقیت محاسبه و ذخیره شد.')),
        );
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _computeResult();

    return Scaffold(
      appBar: AppBar(
        title: const Text('محاسبه‌گر هوشمند کالری (TDEE)'),
      ),
      body: Stepper(
        currentStep: _step,
        onStepTapped: (i) => setState(() => _step = i),
        onStepContinue: () {
          if (_step < 2) {
            setState(() => _step++);
          } else if (result != null && !_saving) {
            _save(result);
          }
        },
        onStepCancel: () {
          if (_step > 0) {
            setState(() => _step--);
          } else {
            Navigator.of(context).pop(false);
          }
        },
        controlsBuilder: (context, details) {
          final isLast = _step == 2;
          return Padding(
            padding: const EdgeInsets.only(top: AppDimensions.md),
            child: Row(
              children: [
                FilledButton(
                  onPressed: isLast && (result == null || _saving)
                      ? null
                      : details.onStepContinue,
                  child: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(isLast ? 'ذخیره اهداف' : 'مرحله بعد'),
                ),
                const SizedBox(width: AppDimensions.sm),
                TextButton(
                  onPressed: details.onStepCancel,
                  child: Text(_step == 0 ? AppStrings.cancel : 'قبلی'),
                ),
              ],
            ),
          );
        },
        steps: [
          Step(
            title: const Text('مشخصات پایه'),
            isActive: _step >= 0,
            content: Column(
              children: [
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'نام (اختیاری)',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                ),
                const SizedBox(height: AppDimensions.sm),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'male', label: Text(AppStrings.male)),
                    ButtonSegment(value: 'female', label: Text(AppStrings.female)),
                  ],
                  selected: {_sex},
                  onSelectionChanged: (s) => setState(() => _sex = s.first),
                ),
                const SizedBox(height: AppDimensions.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ageController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'سن (سال)'),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Expanded(
                      child: TextField(
                        controller: _heightController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'قد (سانتی‌متر)'),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _weightController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'وزن فعلی (ک‌گ)'),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Expanded(
                      child: TextField(
                        controller: _goalWeightController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'وزن هدف (اختیاری)'),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Step(
            title: const Text('سطح فعالیت روزانه'),
            isActive: _step >= 1,
            content: Column(
              children: ActivityLevel.values.map((level) {
                final selected = _activity == level;
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppDimensions.xs),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                      side: BorderSide(
                        color: selected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant,
                      ),
                    ),
                    selected: selected,
                    title: Text(
                      level.labelFa,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(level.descriptionFa),
                    leading: Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: selected ? theme.colorScheme.primary : null,
                    ),
                    onTap: () => setState(() => _activity = level),
                  ),
                );
              }).toList(),
            ),
          ),
          Step(
            title: const Text('هدف و پیش‌نمایش برنامه'),
            isActive: _step >= 2,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: AppDimensions.xs,
                  children: GoalDirection.values.map((dir) {
                    return ChoiceChip(
                      label: Text(dir.labelFa),
                      selected: _direction == dir,
                      onSelected: (_) => setState(() => _direction = dir),
                    );
                  }).toList(),
                ),
                if (_direction != GoalDirection.maintain) ...[
                  const SizedBox(height: AppDimensions.md),
                  Text(
                    'سرعت پیشنهادی (کیلوگرم در هفته):',
                    style: theme.textTheme.labelMedium,
                  ),
                  const SizedBox(height: AppDimensions.xs),
                  Wrap(
                    spacing: AppDimensions.xs,
                    children: [0.25, 0.5, 0.75].map((r) {
                      return ChoiceChip(
                        label: Text('${PersianDigits.formatQuantity(r)} ک‌گ'),
                        selected: (_rate - r).abs() < 0.01,
                        onSelected: (_) => setState(() => _rate = r),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: AppDimensions.md),
                if (result == null)
                  Text(
                    'لطفاً سن (۱۲ تا ۱۱۰)، قد (۱۰۰ تا ۲۵۰) و وزن معتبر وارد کنید.',
                    style: TextStyle(color: theme.colorScheme.error),
                  )
                else
                  Card(
                    color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
                    child: Padding(
                      padding: const EdgeInsets.all(AppDimensions.md),
                      child: Column(
                        children: [
                          Text(
                            'هدف پیشنهادی روزانه',
                            style: theme.textTheme.labelMedium,
                          ),
                          Text(
                            PersianDigits.formatCalories(result.targetKcal, showUnit: true),
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'BMR: ${PersianDigits.formatCalories(result.bmr)} • TDEE: ${PersianDigits.formatCalories(result.tdee)}',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: AppDimensions.sm),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _macroPill('پروتئین', result.proteinG, AppColors.protein),
                              _macroPill('کربو', result.carbsG, AppColors.carbs),
                              _macroPill('چربی', result.fatG, AppColors.fat),
                            ],
                          ),
                          const SizedBox(height: AppDimensions.sm),
                          Text(
                            result.explanationFa,
                            style: theme.textTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _macroPill(String label, double value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$label: ${PersianDigits.formatMacro(value, showUnit: true)}',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

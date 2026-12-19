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
    return Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(builder: (_) => const TdeeCalculatorScreen()),
    );
  }

  @override
  ConsumerState<TdeeCalculatorScreen> createState() =>
      _TdeeCalculatorScreenState();
}

class _TdeeCalculatorScreenState extends ConsumerState<TdeeCalculatorScreen> {
  static const List<String> _stepTitles = [
    'مشخصات پایه',
    'سطح فعالیت',
    'هدف و نتیجه',
  ];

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
    final isDark = theme.brightness == Brightness.dark;
    final result = _computeResult();
    final isLast = _step == 2;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('محاسبه‌گر هوشمند کالری'),
        ),
        body: Column(
          children: [
            // Clean 3-step horizontal indicator
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.lg,
                AppDimensions.sm,
                AppDimensions.lg,
                AppDimensions.md,
              ),
              child: Row(
                children: List.generate(3, (i) {
                  final isActive = i == _step;
                  final isDone = i < _step;
                  return Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                      onTap: () => setState(() => _step = i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                        child: Column(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              height: 6,
                              decoration: BoxDecoration(
                                color: isActive || isDone
                                    ? AppColors.primary
                                    : (isDark
                                        ? AppColors.borderDark
                                        : AppColors.borderLight),
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isDone) ...[
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    size: 14,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 3),
                                ],
                                Flexible(
                                  child: Text(
                                    _stepTitles[i],
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontSize: 11,
                                      fontWeight: isActive || isDone
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isActive
                                          ? AppColors.primary
                                          : (isDone
                                              ? theme.colorScheme.onSurface
                                              : theme.colorScheme.onSurfaceVariant),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),

            // Step Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.lg,
                  AppDimensions.sm,
                  AppDimensions.lg,
                  AppDimensions.xl,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: KeyedSubtree(
                    key: ValueKey(_step),
                    child: switch (_step) {
                      0 => _buildBasicsStep(theme, isDark),
                      1 => _buildActivityStep(theme, isDark),
                      _ => _buildGoalStep(theme, isDark, result),
                    },
                  ),
                ),
              ),
            ),

            // Pinned bottom navigation bar for steps
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.lg,
                  AppDimensions.md,
                  AppDimensions.lg,
                  AppDimensions.md,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  border: Border(
                    top: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () {
                                if (_step > 0) {
                                  setState(() => _step--);
                                } else {
                                  Navigator.of(context).pop(false);
                                }
                              },
                        child: Text(_step == 0 ? AppStrings.cancel : 'مرحله قبل'),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.md),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: isLast && (result == null || _saving)
                            ? null
                            : () {
                                if (_step < 2) {
                                  setState(() => _step++);
                                } else if (result != null) {
                                  _save(result);
                                }
                              },
                        style: FilledButton.styleFrom(
                          minimumSize:
                              const Size.fromHeight(AppDimensions.buttonHeight),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppDimensions.radiusMd),
                          ),
                        ),
                        child: _saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                isLast ? 'ذخیره اهداف' : 'مرحله بعد',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBasicsStep(ThemeData theme, bool isDark) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'مشخصات فردی',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'برای محاسبه دقیق‌تر کالری روزانه مورد نیاز بدنت، این اطلاعات فقط روی دستگاه خودت ذخیره می‌شوند.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: AppDimensions.lg),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'نام (اختیاری)',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
            ),
            const SizedBox(height: AppDimensions.lg),
            Text(
              'جنسیت',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppDimensions.xs),
            SegmentedButton<String>(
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
                  return theme.colorScheme.onSurface;
                }),
                side: WidgetStateProperty.all(
                  BorderSide(color: theme.colorScheme.outlineVariant),
                ),
              ),
              segments: const [
                ButtonSegment(value: 'male', label: Text(AppStrings.male)),
                ButtonSegment(value: 'female', label: Text(AppStrings.female)),
              ],
              selected: {_sex},
              onSelectionChanged: (s) => setState(() => _sex = s.first),
            ),
            const SizedBox(height: AppDimensions.lg),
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
                const SizedBox(width: AppDimensions.md),
                Expanded(
                  child: TextField(
                    controller: _heightController,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'قد (سانتی‌متر)'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.lg),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _weightController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: 'وزن فعلی (ک‌گ)'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: AppDimensions.md),
                Expanded(
                  child: TextField(
                    controller: _goalWeightController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: 'وزن هدف (اختیاری)'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityStep(ThemeData theme, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppDimensions.md),
          child: Text(
            'میزان تحرک هفتگی خودت را انتخاب کن:',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        ...ActivityLevel.values.map((level) {
          final selected = _activity == level;
          return Card(
            margin: const EdgeInsets.only(bottom: AppDimensions.sm),
            color: selected
                ? (isDark ? const Color(0xFF3A291B) : AppColors.primaryLight)
                : theme.colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              side: BorderSide(
                color: selected
                    ? AppColors.primary
                    : theme.colorScheme.outlineVariant,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.md,
                vertical: AppDimensions.xs,
              ),
              title: Text(
                level.labelFa,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected && !isDark ? AppColors.primaryDark : null,
                ),
              ),
              subtitle: Text(
                level.descriptionFa,
                style: theme.textTheme.bodySmall,
              ),
              leading: Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected
                    ? AppColors.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
              onTap: () => setState(() => _activity = level),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildGoalStep(
    ThemeData theme,
    bool isDark,
    TdeeResult? result,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'هدفت چیست؟',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppDimensions.sm),
                Wrap(
                  spacing: AppDimensions.xs,
                  runSpacing: AppDimensions.xs,
                  children: GoalDirection.values.map((dir) {
                    final selected = _direction == dir;
                    return ChoiceChip(
                      label: Text(dir.labelFa),
                      selected: selected,
                      selectedColor: AppColors.primaryLight,
                      checkmarkColor: AppColors.primaryDark,
                      labelStyle: TextStyle(
                        color: selected
                            ? AppColors.primaryDark
                            : theme.colorScheme.onSurface,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                      onSelected: (_) => setState(() => _direction = dir),
                    );
                  }).toList(),
                ),
                if (_direction != GoalDirection.maintain) ...[
                  const SizedBox(height: AppDimensions.lg),
                  Text(
                    'سرعت پیشنهادی (کیلوگرم در هفته):',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.xs),
                  Wrap(
                    spacing: AppDimensions.xs,
                    children: [0.25, 0.5, 0.75].map((r) {
                      final selected = (_rate - r).abs() < 0.01;
                      return ChoiceChip(
                        label: Text('${PersianDigits.formatQuantity(r)} ک‌گ'),
                        selected: selected,
                        selectedColor: AppColors.primaryLight,
                        checkmarkColor: AppColors.primaryDark,
                        labelStyle: TextStyle(
                          color: selected
                              ? AppColors.primaryDark
                              : theme.colorScheme.onSurface,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                        onSelected: (_) => setState(() => _rate = r),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppDimensions.md),
        if (result == null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.lg),
              child: Text(
                'لطفاً در مرحله اول، سن (۱۲ تا ۱۱۰)، قد (۱۰۰ تا ۲۵۰) و وزن معتبر وارد کنید.',
                style: TextStyle(color: theme.colorScheme.error),
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          Card(
            color: isDark ? const Color(0xFF33261B) : AppColors.primaryLight,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
              side: BorderSide(
                color: AppColors.primary.withValues(alpha: 0.45),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.lg),
              child: Column(
                children: [
                  Text(
                    'هدف پیشنهادی روزانه',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.xs),
                  Text(
                    PersianDigits.formatCalories(result.targetKcal,
                        showUnit: true),
                    style: theme.textTheme.displayMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'متابولیسم پایه: ${PersianDigits.formatCalories(result.bmr)} • کالری نگهدارنده: ${PersianDigits.formatCalories(result.tdee)}',
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppDimensions.md),
                  Wrap(
                    spacing: AppDimensions.xs,
                    runSpacing: AppDimensions.xs,
                    alignment: WrapAlignment.center,
                    children: [
                      _macroPill('پروتئین', result.proteinG, AppColors.protein),
                      _macroPill('کربوهیدرات', result.carbsG, AppColors.carbs),
                      _macroPill('چربی', result.fatG, AppColors.fat),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.md),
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
    );
  }

  Widget _macroPill(String label, double value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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

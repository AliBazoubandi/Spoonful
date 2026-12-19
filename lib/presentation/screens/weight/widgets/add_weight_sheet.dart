import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/presentation/state/weight_providers.dart';
import 'package:spoonful/presentation/widgets/jalali_date_picker_dialog.dart';

class AddWeightSheet extends ConsumerStatefulWidget {
  final double? initialWeight;
  final String? initialDateIso;

  const AddWeightSheet({
    super.key,
    this.initialWeight,
    this.initialDateIso,
  });

  static Future<void> show(
    BuildContext context, {
    double? initialWeight,
    String? initialDateIso,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AddWeightSheet(
        initialWeight: initialWeight,
        initialDateIso: initialDateIso,
      ),
    );
  }

  @override
  ConsumerState<AddWeightSheet> createState() => _AddWeightSheetState();
}

class _AddWeightSheetState extends ConsumerState<AddWeightSheet> {
  late Jalali _selectedJalali;
  late TextEditingController _weightController;
  late TextEditingController _noteController;
  double _currentWeight = 70.0;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.initialDateIso != null) {
      _selectedJalali = JalaliUtils.fromIsoDate(widget.initialDateIso!);
    } else {
      _selectedJalali = JalaliUtils.now();
    }

    if (widget.initialWeight != null && widget.initialWeight! > 0) {
      _currentWeight = widget.initialWeight!;
    }

    _weightController = TextEditingController(
      text: PersianDigits.formatWeightNumber(_currentWeight),
    );
    _noteController = TextEditingController();
  }

  @override
  void dispose() {
    _weightController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _adjustWeight(double delta) {
    setState(() {
      _currentWeight = (_currentWeight + delta).clamp(20.0, 300.0);
      // Round to 1 decimal place
      _currentWeight = (double.parse(_currentWeight.toStringAsFixed(1)));
      _weightController.text =
          PersianDigits.formatWeightNumber(_currentWeight);
      _errorMessage = null;
    });
  }

  Future<void> _pickDate() async {
    final now = JalaliUtils.now();
    final picked = await showJalaliDatePicker(
      context: context,
      initialDate: _selectedJalali,
      firstDate: Jalali(1390, 1, 1),
      lastDate: now.addDays(30),
    );

    if (picked != null) {
      setState(() {
        _selectedJalali = picked;
      });
    }
  }

  Future<void> _save() async {
    final parsed = PersianDigits.parseDouble(_weightController.text);
    if (parsed == null || parsed <= 0) {
      setState(() {
        _errorMessage = AppStrings.invalidNumber;
      });
      return;
    }

    if (parsed < 20.0 || parsed > 300.0) {
      setState(() {
        _errorMessage = 'وزن وارد شده باید بین ۲۰ تا ۳۰۰ کیلوگرم باشد.';
      });
      return;
    }

    final repo = ref.read(weightRepositoryProvider);
    final isoDate = JalaliUtils.toIsoDateFromJalali(_selectedJalali);
    final note = _noteController.text.trim();

    await repo.upsertWeightEntry(
      date: isoDate,
      weightKg: parsed,
      note: note.isEmpty ? null : note,
    );

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'وزن ${PersianDigits.formatWeight(parsed)} برای ${JalaliUtils.formatDate(_selectedJalali)} ثبت شد.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = JalaliUtils.now();
    final yesterday = JalaliUtils.yesterday();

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

            // Header Title
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppDimensions.sm),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainerLight
                        .withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  ),
                  child: const Icon(
                    Icons.monitor_weight_rounded,
                    color: AppColors.primaryLight,
                  ),
                ),
                const SizedBox(width: AppDimensions.md),
                Expanded(
                  child: Text(
                    AppStrings.addWeight,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),

            // Date selector chips
            Text(
              'تاریخ ثبت',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppDimensions.xs),
            Wrap(
              spacing: AppDimensions.sm,
              runSpacing: AppDimensions.xs,
              children: [
                ChoiceChip(
                  label: const Text(AppStrings.today),
                  selected: JalaliUtils.isSameDay(_selectedJalali, today),
                  onSelected: (selected) {
                    if (selected) setState(() => _selectedJalali = today);
                  },
                ),
                ChoiceChip(
                  label: const Text(AppStrings.yesterday),
                  selected: JalaliUtils.isSameDay(_selectedJalali, yesterday),
                  onSelected: (selected) {
                    if (selected) setState(() => _selectedJalali = yesterday);
                  },
                ),
                ActionChip(
                  avatar: const Icon(Icons.calendar_today_rounded, size: 16),
                  label: Text(
                    JalaliUtils.isSameDay(_selectedJalali, today) ||
                            JalaliUtils.isSameDay(_selectedJalali, yesterday)
                        ? 'تاریخ دیگر...'
                        : JalaliUtils.formatDate(_selectedJalali),
                  ),
                  onPressed: _pickDate,
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.lg),

            // Weight Display & Stepper
            Container(
              padding: const EdgeInsets.all(AppDimensions.md),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      SizedBox(
                        width: 140,
                        child: TextField(
                          controller: _weightController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            isDense: true,
                          ),
                          onChanged: (val) {
                            final parsed = PersianDigits.parseDouble(val);
                            if (parsed != null && parsed > 0) {
                              _currentWeight = parsed;
                              if (_errorMessage != null) {
                                setState(() => _errorMessage = null);
                              }
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: AppDimensions.xs),
                      Text(
                        AppStrings.weightKgUnit,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.sm),

                  // Quick steppers
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton(
                        onPressed: () => _adjustWeight(-0.5),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          minimumSize: const Size(44, 36),
                        ),
                        child: const Text('۰٫۵-'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () => _adjustWeight(-0.1),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          minimumSize: const Size(44, 36),
                        ),
                        child: const Text('۰٫۱-'),
                      ),
                      const SizedBox(width: 16),
                      OutlinedButton(
                        onPressed: () => _adjustWeight(0.1),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          minimumSize: const Size(44, 36),
                        ),
                        child: const Text('۰٫۱+'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () => _adjustWeight(0.5),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          minimumSize: const Size(44, 36),
                        ),
                        child: const Text('۰٫۵+'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (_errorMessage != null) ...[
              const SizedBox(height: AppDimensions.sm),
              Text(
                _errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: AppDimensions.md),

            // Optional note field
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: AppStrings.weightNote,
                hintText: 'مثلاً ناشتا، بعد از تمرین...',
                prefixIcon: Icon(Icons.edit_note_rounded),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            // Save button
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check_rounded),
              label: const Text(AppStrings.save),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

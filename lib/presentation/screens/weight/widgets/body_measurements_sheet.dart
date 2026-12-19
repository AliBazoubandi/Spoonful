import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/presentation/state/feature_providers.dart';

/// Body circumference measurements sheet (waist, hip, chest, arm) (F-10).
class BodyMeasurementsSheet extends ConsumerStatefulWidget {
  const BodyMeasurementsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const BodyMeasurementsSheet(),
    );
  }

  @override
  ConsumerState<BodyMeasurementsSheet> createState() =>
      _BodyMeasurementsSheetState();
}

class _BodyMeasurementsSheetState extends ConsumerState<BodyMeasurementsSheet> {
  final _waistController = TextEditingController();
  final _hipController = TextEditingController();
  final _chestController = TextEditingController();
  final _armController = TextEditingController();
  final _noteController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _waistController.dispose();
    _hipController.dispose();
    _chestController.dispose();
    _armController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final waist = PersianDigits.parseDouble(_waistController.text);
    final hip = PersianDigits.parseDouble(_hipController.text);
    final chest = PersianDigits.parseDouble(_chestController.text);
    final arm = PersianDigits.parseDouble(_armController.text);
    if (waist == null && hip == null && chest == null && arm == null) return;

    setState(() => _saving = true);
    try {
      final todayIso = JalaliUtils.toIsoDateFromJalali(JalaliUtils.now());
      final note = _noteController.text.trim();
      await ref.read(wellnessRepositoryProvider).upsertMeasurement(
            date: todayIso,
            waistCm: waist,
            hipCm: hip,
            chestCm: chest,
            armCm: arm,
            note: note.isEmpty ? null : note,
          );
      _waistController.clear();
      _hipController.clear();
      _chestController.clear();
      _armController.clear();
      _noteController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اندازه‌گیری‌های امروز ثبت شد.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final listAsync = ref.watch(bodyMeasurementsStreamProvider);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: EdgeInsets.only(
        left: AppDimensions.lg,
        right: AppDimensions.lg,
        top: AppDimensions.lg,
        bottom: AppDimensions.lg + bottomInset,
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
            Row(
              children: [
                Icon(Icons.straighten_rounded, color: theme.colorScheme.primary),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: Text(
                    'اندازه‌گیری سایز بدن (سانتی‌متر)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _waistController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'دور کمر'),
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: TextField(
                    controller: _hipController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'دور باسن'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _chestController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'دور سینه'),
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: TextField(
                    controller: _armController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'دور بازو'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(labelText: 'یادداشت (اختیاری)'),
            ),
            const SizedBox(height: AppDimensions.md),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check_rounded),
              label: const Text(AppStrings.save),
            ),
            const SizedBox(height: AppDimensions.lg),
            listAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (entries) {
                if (entries.isEmpty) {
                  return Text(
                    'هنوز اندازه‌گیری ثبت نشده است.',
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'تاریخچه اندازه‌گیری‌ها',
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: AppDimensions.xs),
                    ...entries.map((e) {
                      final parts = <String>[];
                      if (e.waistCm != null) {
                        parts.add('کمر: ${PersianDigits.formatQuantity(e.waistCm!)}');
                      }
                      if (e.hipCm != null) {
                        parts.add('باسن: ${PersianDigits.formatQuantity(e.hipCm!)}');
                      }
                      if (e.chestCm != null) {
                        parts.add('سینه: ${PersianDigits.formatQuantity(e.chestCm!)}');
                      }
                      if (e.armCm != null) {
                        parts.add('بازو: ${PersianDigits.formatQuantity(e.armCm!)}');
                      }
                      return Card(
                        margin: const EdgeInsets.only(bottom: AppDimensions.xs),
                        child: ListTile(
                          dense: true,
                          title: Text(e.formattedDate),
                          subtitle: Text(parts.join(' • ')),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18),
                            onPressed: () {
                              ref
                                  .read(wellnessRepositoryProvider)
                                  .deleteMeasurement(e.id);
                            },
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

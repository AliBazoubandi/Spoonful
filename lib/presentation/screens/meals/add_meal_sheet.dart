import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/meal_models.dart';
import 'package:spoonful/presentation/state/feature_providers.dart';
import 'package:spoonful/presentation/state/meal_providers.dart';

/// Modal bottom sheet for adding a new meal or renaming an existing one.
class AddMealSheet extends ConsumerStatefulWidget {
  final String dateIso;
  final MealEntity? existingMeal;

  const AddMealSheet({
    super.key,
    required this.dateIso,
    this.existingMeal,
  });

  static Future<int?> show(
    BuildContext context, {
    required String dateIso,
    MealEntity? existingMeal,
  }) {
    return showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AddMealSheet(
          dateIso: dateIso,
          existingMeal: existingMeal,
        ),
      ),
    );
  }

  @override
  ConsumerState<AddMealSheet> createState() => _AddMealSheetState();
}

class _AddMealSheetState extends ConsumerState<AddMealSheet> {
  late final TextEditingController _titleController;
  late TimeOfDay _selectedTime;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.existingMeal?.title ?? '',
    );
    final existingTime = widget.existingMeal?.time;
    if (existingTime != null && existingTime.contains(':')) {
      final parts = existingTime.split(':');
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h != null && m != null && h >= 0 && h < 24 && m >= 0 && m < 60) {
        _selectedTime = TimeOfDay(hour: h, minute: m);
      } else {
        _selectedTime = TimeOfDay.now();
      }
    } else {
      _selectedTime = TimeOfDay.now();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    setState(() => _isLoading = true);
    final repo = ref.read(mealRepositoryProvider);

    try {
      final timeStr = _formatTimeOfDay(_selectedTime);
      if (widget.existingMeal != null) {
        await repo.updateMeal(
          mealId: widget.existingMeal!.id,
          title: title,
          time: timeStr,
        );
        if (mounted) Navigator.of(context).pop(widget.existingMeal!.id);
      } else {
        final mealId = await repo.createMeal(
          date: widget.dateIso,
          title: title,
          time: timeStr,
        );
        if (mounted) Navigator.of(context).pop(mealId);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final suggestionsAsync = ref.watch(mealTitleSuggestionsProvider);
    final isEditing = widget.existingMeal != null;

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.only(
        left: AppDimensions.xl,
        right: AppDimensions.xl,
        top: AppDimensions.xl,
        bottom: AppDimensions.xl + bottomInset,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusXl),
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
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.black12,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.md),

            // Sheet Title
            Row(
              children: [
                Icon(
                  isEditing ? Icons.edit_note_rounded : Icons.restaurant_rounded,
                  color: AppColors.primaryDark,
                ),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  isEditing ? AppStrings.renameMeal : AppStrings.addMeal,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.lg),

            // Title Input
            TextField(
              controller: _titleController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: AppStrings.mealTitleHint,
                hintText: 'مثال: ناهار، عصرانه، یا یه سیب عصرونه',
                prefixIcon: const Icon(Icons.label_outline_rounded),
                suffixIcon: _titleController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _titleController.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppDimensions.md),

            // Suggestion Chips
            suggestionsAsync.when(
              data: (suggestions) {
                if (suggestions.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.chooseSuggestedTitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          ),
                    ),
                    const SizedBox(height: AppDimensions.xs),
                    Wrap(
                      spacing: AppDimensions.xs,
                      runSpacing: AppDimensions.xs,
                      children: suggestions.map((title) {
                        final isSelected = _titleController.text.trim() == title;
                        return ChoiceChip(
                          label: Text(title),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              _titleController.text = title;
                            });
                          },
                          selectedColor: AppColors.primaryLight,
                          checkmarkColor: AppColors.primaryDark,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? AppColors.primaryDark
                                : (isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.textPrimaryLight),
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppDimensions.md),
                  ],
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),

            // Saved Meal Templates Section (F-03, create mode)
            if (!isEditing)
              ref.watch(mealTemplatesStreamProvider).when(
                    data: (templates) {
                      if (templates.isEmpty) return const SizedBox.shrink();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'الگوهای ذخیره‌شده:',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: AppDimensions.xs),
                          Wrap(
                            spacing: AppDimensions.xs,
                            runSpacing: AppDimensions.xs,
                            children: templates.map((t) {
                              return InputChip(
                                avatar: const Icon(Icons.bookmark_rounded, size: 16),
                                label: Text('${t.name} (${t.formattedTotalKcal})'),
                                onPressed: () async {
                                  final mealId = await ref
                                      .read(templateRepositoryProvider)
                                      .applyTemplateToDate(
                                        template: t,
                                        dateIso: widget.dateIso,
                                        time: _formatTimeOfDay(_selectedTime),
                                      );
                                  if (context.mounted) {
                                    Navigator.of(context).pop(mealId);
                                  }
                                },
                                onDeleted: () {
                                  ref
                                      .read(templateRepositoryProvider)
                                      .deleteTemplate(t.id);
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: AppDimensions.md),
                        ],
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),

            // Time Picker Row (available for both create and edit)
            InkWell(
              onTap: _pickTime,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.md,
                  vertical: AppDimensions.sm,
                ),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  ),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.access_time_rounded, size: 20),
                    const SizedBox(width: AppDimensions.sm),
                    Text(
                      'زمان وعده: ${PersianDigits.toPersian(_formatTimeOfDay(_selectedTime))}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.chevron_left_rounded,
                      size: 20,
                      textDirection: TextDirection.ltr,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            // Submit Button
            FilledButton(
              onPressed: _titleController.text.trim().isEmpty || _isLoading
                  ? null
                  : _submit,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : Text(
                      isEditing ? 'ذخیره تغییرات' : 'ثبت و ادامه',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

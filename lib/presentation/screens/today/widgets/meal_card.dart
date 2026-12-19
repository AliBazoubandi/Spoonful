import 'package:flutter/material.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/meal_models.dart';

/// Reusable card displaying a meal slot, its logged items, and management actions.
class MealCard extends StatefulWidget {
  final MealEntity meal;
  final VoidCallback onAddFood;
  final VoidCallback onQuickAdd;
  final VoidCallback onRename;
  final VoidCallback onDeleteMeal;
  final Function(MealItemEntity item) onDeleteItem;
  final Function(MealItemEntity item) onEditItem;
  final VoidCallback? onSaveTemplate;
  final VoidCallback? onNlQuickAdd;
  final Function(MealItemEntity item)? onMoveItem;

  const MealCard({
    super.key,
    required this.meal,
    required this.onAddFood,
    required this.onQuickAdd,
    required this.onRename,
    required this.onDeleteMeal,
    required this.onDeleteItem,
    required this.onEditItem,
    this.onSaveTemplate,
    this.onNlQuickAdd,
    this.onMoveItem,
  });

  @override
  State<MealCard> createState() => _MealCardState();
}

class _MealCardState extends State<MealCard> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final meal = widget.meal;

    return Card(
      margin: const EdgeInsets.only(bottom: AppDimensions.md),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        side: BorderSide(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Row
          InkWell(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppDimensions.radiusLg),
            ),
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.md,
                vertical: AppDimensions.sm,
              ),
              child: Row(
                children: [
                  // Meal Title & Time
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            meal.title,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (meal.time != null && meal.time!.isNotEmpty) ...[
                          const SizedBox(width: AppDimensions.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              PersianDigits.toPersian(meal.time!),
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: isDark
                                        ? AppColors.textMutedDark
                                        : AppColors.textMutedLight,
                                  ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Total Calories Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.sm,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                    ),
                    child: Text(
                      meal.formattedTotalKcalShort,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.xs),

                  // Expand/collapse icon
                  Icon(
                    _isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                  ),

                  // Menu actions
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded, size: 20),
                    onSelected: (action) {
                      switch (action) {
                        case 'rename':
                          widget.onRename();
                          break;
                        case 'delete':
                          widget.onDeleteMeal();
                          break;
                        case 'quick_add':
                          widget.onQuickAdd();
                          break;
                        case 'nl_add':
                          widget.onNlQuickAdd?.call();
                          break;
                        case 'save_template':
                          widget.onSaveTemplate?.call();
                          break;
                      }
                    },
                    itemBuilder: (context) => [
                      if (widget.onNlQuickAdd != null)
                        const PopupMenuItem(
                          value: 'nl_add',
                          child: Row(
                            children: [
                              Icon(Icons.auto_fix_high_rounded, size: 18, color: AppColors.primary),
                              SizedBox(width: 8),
                              Text('ثبت متنی سریع'),
                            ],
                          ),
                        ),
                      PopupMenuItem(
                        value: 'quick_add',
                        child: Row(
                          children: [
                            Icon(Icons.flash_on_rounded, size: 18, color: AppColors.accentSaffron),
                            const SizedBox(width: 8),
                            const Text(AppStrings.quickAdd),
                          ],
                        ),
                      ),
                      if (widget.onSaveTemplate != null && meal.items.isNotEmpty)
                        const PopupMenuItem(
                          value: 'save_template',
                          child: Row(
                            children: [
                              Icon(Icons.bookmark_add_outlined, size: 18),
                              SizedBox(width: 8),
                              Text('ذخیره به عنوان الگو'),
                            ],
                          ),
                        ),
                      const PopupMenuItem(
                        value: 'rename',
                        child: Row(
                          children: [
                            Icon(Icons.edit_rounded, size: 18),
                            SizedBox(width: 8),
                            Text(AppStrings.renameMeal),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                            SizedBox(width: 8),
                            Text(AppStrings.deleteMeal, style: TextStyle(color: Colors.redAccent)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Items list (if expanded)
          if (_isExpanded) ...[
            const Divider(height: 1),
            if (meal.items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.lg,
                  vertical: AppDimensions.lg,
                ),
                child: Center(
                  child: Text(
                    'هنوز خوراکی‌ای در این وعده ثبت نشده است.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: isDark
                              ? AppColors.textMutedDark
                              : AppColors.textMutedLight,
                        ),
                  ),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: meal.items.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = meal.items[index];
                  return _buildItemRow(context, item, isDark);
                },
              ),

            // Bottom Action Bar
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.sm,
                vertical: AppDimensions.xs,
              ),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.02) : Colors.black.withValues(alpha: 0.015),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(AppDimensions.radiusLg),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.onAddFood,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text(AppStrings.addItemToMeal),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.xs),
                  IconButton(
                    tooltip: AppStrings.quickAdd,
                    icon: Icon(Icons.flash_on_rounded, color: AppColors.accentSaffron),
                    onPressed: widget.onQuickAdd,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItemRow(BuildContext context, MealItemEntity item, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.md,
        vertical: AppDimensions.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Food details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.foodNameSnapshot,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      item.formattedQuantityWithUnit,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          ),
                    ),
                    if (item.formattedGrams != null) ...[
                      const SizedBox(width: 4),
                      Text(
                        '(${item.formattedGrams})',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: isDark
                                  ? AppColors.textMutedDark
                                  : AppColors.textMutedLight,
                              fontSize: 11,
                            ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),

                // Macro pill badges
                Row(
                  children: [
                    _buildMicroPill('پ: ${PersianDigits.formatMacro(item.protein)}', AppColors.protein),
                    const SizedBox(width: 4),
                    _buildMicroPill('ک: ${PersianDigits.formatMacro(item.carbs)}', AppColors.carbs),
                    const SizedBox(width: 4),
                    _buildMicroPill('چ: ${PersianDigits.formatMacro(item.fat)}', AppColors.fat),
                  ],
                ),
              ],
            ),
          ),

          // Calories
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                item.formattedKcal,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.onMoveItem != null)
                    IconButton(
                      icon: const Icon(Icons.drive_file_move_outlined, size: 18),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'انتقال به وعده دیگر',
                      onPressed: () => widget.onMoveItem!(item),
                    ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    visualDensity: VisualDensity.compact,
                    tooltip: 'ویرایش مقدار',
                    onPressed: () => widget.onEditItem(item),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                    visualDensity: VisualDensity.compact,
                    tooltip: 'حذف',
                    onPressed: () => widget.onDeleteItem(item),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMicroPill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';
import 'package:spoonful/domain/models/meal_models.dart';
import 'package:spoonful/presentation/screens/food/food_log_sheet.dart';
import 'package:spoonful/presentation/screens/food/persian_nl_quick_add_sheet.dart';
import 'package:spoonful/presentation/screens/food/quick_add_dialog.dart';
import 'package:spoonful/presentation/screens/meals/add_meal_sheet.dart';
import 'package:spoonful/presentation/screens/settings/widgets/goals_editor_dialog.dart';
import 'package:spoonful/presentation/screens/today/widgets/goals_summary_card.dart';
import 'package:spoonful/presentation/screens/today/widgets/meal_card.dart';
import 'package:spoonful/presentation/screens/today/widgets/water_card.dart';
import 'package:spoonful/presentation/state/feature_providers.dart';
import 'package:spoonful/presentation/state/food_providers.dart';
import 'package:spoonful/presentation/state/meal_providers.dart';
import 'package:spoonful/presentation/state/settings_providers.dart';
import 'package:spoonful/presentation/state/theme_provider.dart';
import 'package:spoonful/presentation/widgets/hamster/hamster_mascot.dart';
import 'package:spoonful/presentation/widgets/hamster/mascot_companion_card.dart';

class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  void _previousDay() {
    final current = ref.read(selectedDateProvider);
    ref.read(selectedDateProvider.notifier).state = current.addDays(-1);
  }

  void _nextDay() {
    final current = ref.read(selectedDateProvider);
    ref.read(selectedDateProvider.notifier).state = current.addDays(1);
  }

  void _resetToToday() {
    ref.read(selectedDateProvider.notifier).state = JalaliUtils.now();
  }

  Future<void> _openAddMeal() async {
    final isoDate = ref.read(selectedIsoDateProvider);
    await AddMealSheet.show(context, dateIso: isoDate);
  }

  Future<void> _repeatYesterday() async {
    final selected = ref.read(selectedDateProvider);
    final sourceIso = JalaliUtils.toIsoDateFromJalali(selected.addDays(-1));
    final targetIso = JalaliUtils.toIsoDateFromJalali(selected);
    final count = await ref.read(mealRepositoryProvider).copyMealsFromDate(
          sourceIso: sourceIso,
          targetIso: targetIso,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          count > 0
              ? 'وعده‌های روز قبل کپی شدند.'
              : 'در روز قبل وعده‌ای برای کپی وجود ندارد.',
        ),
      ),
    );
  }

  Future<void> _saveMealAsTemplate(MealEntity meal) async {
    await ref.read(templateRepositoryProvider).saveMealAsTemplate(
          name: meal.title,
          items: meal.items,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('الگوی «${meal.title}» ذخیره شد.')),
    );
  }

  Future<void> _moveItemToAnotherMeal(
    MealEntity currentMeal,
    MealItemEntity item,
    List<MealEntity> allMeals,
  ) async {
    final others = allMeals.where((m) => m.id != currentMeal.id).toList();
    if (others.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('وعده دیگری در این روز وجود ندارد.')),
      );
      return;
    }

    final targetId = await showModalBottomSheet<int>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppDimensions.md),
              child: Text(
                'انتقال «${item.foodNameSnapshot}» به:',
                style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            ...others.map(
              (m) => ListTile(
                leading: const Icon(Icons.restaurant_menu_rounded),
                title: Text(m.title),
                onTap: () => Navigator.of(ctx).pop(m.id),
              ),
            ),
          ],
        ),
      ),
    );

    if (targetId != null) {
      final repo = ref.read(mealRepositoryProvider);
      await repo.moveMealItem(itemId: item.id, targetMealId: targetId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('«${item.foodNameSnapshot}» منتقل شد.'),
            action: SnackBarAction(
              label: AppStrings.undo,
              onPressed: () => repo.moveMealItem(
                itemId: item.id,
                targetMealId: currentMeal.id,
              ),
            ),
          ),
        );
      }
    }
  }

  Future<void> _deleteMeal(MealEntity meal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text(AppStrings.deleteMeal),
          content: Text('آیا مطمئنید می‌خواهید وعده «${meal.title}» و همه خوراکی‌های آن را حذف کنید؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      final repo = ref.read(mealRepositoryProvider);
      await repo.deleteMeal(meal.id);
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('وعده «${meal.title}» حذف شد.'),
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: AppStrings.undo,
              textColor: AppColors.accentSaffron,
              onPressed: () async {
                await repo.restoreMeal(meal);
              },
            ),
          ),
        );
      }
    }
  }

  Future<void> _deleteItem(MealItemEntity item) async {
    final repo = ref.read(mealRepositoryProvider);
    final deleted = await repo.deleteMealItem(item.id);

    if (deleted != null && mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('«${item.foodNameSnapshot}» حذف شد.'),
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: AppStrings.undo,
            textColor: AppColors.accentSaffron,
            onPressed: () async {
              await repo.restoreMealItem(deleted);
            },
          ),
        ),
      );
    }
  }

  Future<void> _editItem(MealEntity meal, MealItemEntity item) async {
    if (item.foodId != null) {
      final foodRepo = ref.read(foodRepositoryProvider);
      final foodWithUnits = await foodRepo.getFoodById(item.foodId!);
      if (foodWithUnits != null && mounted) {
        await FoodLogSheet.show(
          context,
          food: foodWithUnits,
          mealId: meal.id,
          mealTitle: meal.title,
          existingItem: item,
        );
        return;
      }
    }

    // If quick-add item without foodId (or food not found), open quick-add edit dialog
    if (mounted) {
      await QuickAddDialog.show(
        context,
        mealId: meal.id,
        mealTitle: meal.title,
        existingItem: item,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedDate = ref.watch(selectedDateProvider);
    final isoDate = ref.watch(selectedIsoDateProvider);
    final isToday = JalaliUtils.isSameDay(selectedDate, JalaliUtils.now());

    final mealsAsync = ref.watch(mealsForSelectedDateProvider);
    final totals = ref.watch(dailyTotalsProvider);
    final settings = ref.watch(userSettingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('🥄 ', style: TextStyle(fontSize: 20)),
            Text(AppStrings.appName),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'جستجوی خوراکی‌ها',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => context.push('/foods'),
          ),
          IconButton(
            tooltip: AppStrings.theme,
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
            onPressed: () {
              ref.read(themeModeProvider.notifier).toggleTheme(
                    currentBrightness: Theme.of(context).brightness,
                  );
            },
          ),
          const SizedBox(width: AppDimensions.sm),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddMeal,
        icon: const Icon(Icons.add_rounded),
        label: const Text(AppStrings.addMeal),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(mealsForSelectedDateProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.lg,
            vertical: AppDimensions.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Jalali Date Bar
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.md,
                    vertical: AppDimensions.sm,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.chevron_right_rounded,
                          textDirection: TextDirection.ltr,
                        ),
                        tooltip: 'روز قبل',
                        onPressed: _previousDay,
                      ),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                          onTap: _resetToToday,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      JalaliUtils.formatFullDate(selectedDate),
                                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    if (isToday) ...[
                                      const SizedBox(width: AppDimensions.xs),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryLight,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          AppStrings.today,
                                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                                color: AppColors.primaryDark,
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isoDate,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: isDark
                                            ? AppColors.textMutedDark
                                            : AppColors.textMutedLight,
                                        fontSize: 11,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.chevron_left_rounded,
                          textDirection: TextDirection.ltr,
                        ),
                        tooltip: 'روز بعد',
                        onPressed: _nextDay,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.md),

              // 2. Goals & Progress Summary Card
              GoalsSummaryCard(
                totals: totals,
                settings: settings,
                onOpenGoalsEditor: () {
                  GoalsEditorDialog.show(context, settings);
                },
              ),
              const SizedBox(height: AppDimensions.md),

              // 2.5 Water / Hydration Tracker Card (F-10)
              const WaterCard(),
              const SizedBox(height: AppDimensions.md),

              // 2.6 Mascot Companion Card
              MascotCompanionCard(
                totals: totals,
                settings: settings,
                onAddMeal: _openAddMeal,
              ),
              const SizedBox(height: AppDimensions.lg),

              // 3. Meals List (drag-to-reorder enabled)
              mealsAsync.when(
                data: (meals) {
                  if (meals.isEmpty) {
                    return _buildEmptyState(context, isDark);
                  }

                  return ReorderableListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: true,
                    itemCount: meals.length,
                    onReorderItem: (oldIndex, newIndex) {
                      final ids = meals.map((m) => m.id).toList();
                      final moved = ids.removeAt(oldIndex);
                      ids.insert(newIndex, moved);
                      ref.read(mealRepositoryProvider).reorderMeals(ids);
                    },
                    itemBuilder: (context, index) {
                      final meal = meals[index];
                      return MealCard(
                        key: ValueKey(meal.id),
                        meal: meal,
                        onAddFood: () {
                          context.push(
                            '/foods',
                            extra: {
                              'mealId': meal.id,
                              'mealTitle': meal.title,
                            },
                          );
                        },
                        onQuickAdd: () {
                          QuickAddDialog.show(
                            context,
                            mealId: meal.id,
                            mealTitle: meal.title,
                          );
                        },
                        onNlQuickAdd: () {
                          PersianNlQuickAddSheet.show(
                            context,
                            mealId: meal.id,
                            mealTitle: meal.title,
                          );
                        },
                        onSaveTemplate: () => _saveMealAsTemplate(meal),
                        onMoveItem: (item) =>
                            _moveItemToAnotherMeal(meal, item, meals),
                        onRename: () {
                          AddMealSheet.show(
                            context,
                            dateIso: isoDate,
                            existingMeal: meal,
                          );
                        },
                        onDeleteMeal: () => _deleteMeal(meal),
                        onDeleteItem: (item) => _deleteItem(item),
                        onEditItem: (item) => _editItem(meal, item),
                      );
                    },
                  );
                },
                loading: () => const Padding(
                  padding: EdgeInsets.all(AppDimensions.xxxl),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (err, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.xl),
                    child: Text('خطا در بارگذاری وعده‌ها: $err'),
                  ),
                ),
              ),

              const SizedBox(height: 80), // Padding for floating action button
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isDark) {
    return Card(
      elevation: 0,
      color: isDark ? AppColors.surfaceDark : AppColors.cardLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        side: BorderSide(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.xl,
          vertical: AppDimensions.xxxl,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const HamsterMascot(
              mood: HamsterMood.hungry,
              size: 130,
              showSpeechBubble: false,
            ),
            const SizedBox(height: AppDimensions.md),
            Text(
              AppStrings.emptyDayTitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.xs),
            Text(
              AppStrings.emptyDaySubtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.xl),
            FilledButton.icon(
              onPressed: _openAddMeal,
              icon: const Icon(Icons.add_rounded),
              label: const Text('افزودن اولین وعده'),
            ),
            const SizedBox(height: AppDimensions.xs),
            OutlinedButton.icon(
              onPressed: _repeatYesterday,
              icon: const Icon(Icons.copy_all_rounded),
              label: const Text('کپی وعده‌ها از دیروز'),
            ),
          ],
        ),
      ),
    );
  }
}

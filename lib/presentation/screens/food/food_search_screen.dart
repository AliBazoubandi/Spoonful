import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/food_models.dart';
import 'package:spoonful/domain/services/nutrition_calculator.dart';
import 'package:spoonful/presentation/screens/food/barcode_lookup_dialog.dart';
import 'package:spoonful/presentation/screens/food/food_log_sheet.dart';
import 'package:spoonful/presentation/screens/food/food_override_dialog.dart';
import 'package:spoonful/presentation/screens/food/persian_nl_quick_add_sheet.dart';
import 'package:spoonful/presentation/screens/food/quick_add_dialog.dart';
import 'package:spoonful/presentation/screens/meals/add_meal_sheet.dart';
import 'package:spoonful/presentation/state/food_providers.dart';
import 'package:spoonful/presentation/state/meal_providers.dart';

class FoodSearchScreen extends ConsumerStatefulWidget {
  final int? mealId; // If provided, tapping adds food to this meal
  final String? mealTitle;

  const FoodSearchScreen({
    super.key,
    this.mealId,
    this.mealTitle,
  });

  @override
  ConsumerState<FoodSearchScreen> createState() => _FoodSearchScreenState();
}

class _FoodSearchScreenState extends ConsumerState<FoodSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Map<int, FoodWithUnits> _tray = {};
  Timer? _debounce;
  bool _committingTray = false;

  Future<void> _commitTray() async {
    if (_tray.isEmpty || widget.mealId == null) return;
    setState(() => _committingTray = true);
    try {
      final batch = <({
        int? foodId,
        String foodNameSnapshot,
        double quantity,
        String unitType,
        double? grams,
        double kcal,
        double protein,
        double carbs,
        double fat,
      })>[];
      final foodRepo = ref.read(foodRepositoryProvider);
      for (final item in _tray.values) {
        final usage = await foodRepo.getFoodUsage(item.food.id);
        final unit = usage?.lastUnitType ?? item.food.defaultUnitType;
        final qty = usage != null && usage.lastQuantity > 0
            ? usage.lastQuantity
            : (unit == FoodUnitType.gram ? 100.0 : 1.0);
        final calc = NutritionCalculator.calculateNutrition(
          food: item,
          unitType: unit,
          quantity: qty,
        );
        batch.add((
          foodId: item.food.id,
          foodNameSnapshot: item.food.nameFa,
          quantity: qty,
          unitType: unit.name,
          grams: calc.grams,
          kcal: calc.kcal,
          protein: calc.protein,
          carbs: calc.carbs,
          fat: calc.fat,
        ));
      }

      await ref.read(mealRepositoryProvider).addMealItemsBatch(
            mealId: widget.mealId!,
            items: batch,
          );
      ref.invalidate(recentFoodsProvider);
      if (mounted) {
        final count = batch.length;
        setState(() => _tray.clear());
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${PersianDigits.toPersian(count)} خوراکی در «${widget.mealTitle ?? "وعده"}» ثبت شد.',
            ),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) setState(() => _committingTray = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), () {
      if (mounted) {
        ref.read(foodSearchQueryProvider.notifier).state = query;
      }
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    ref.read(foodSearchQueryProvider.notifier).state = '';
  }

  Future<void> _selectOrCreateMealAndLog(BuildContext context, FoodWithUnits item) async {
    final targetIso = ref.read(selectedIsoDateProvider);
    final mealRepo = ref.read(mealRepositoryProvider);
    final meals = await mealRepo.getMealsForDate(targetIso);

    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(ctx).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusXl)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppDimensions.lg, vertical: AppDimensions.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'ثبت «${item.food.nameFa}» در وعده',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'برای ثبت این خوراکی، وعده مورد نظرتان را انتخاب کنید:',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: AppDimensions.md),
              if (meals.isNotEmpty) ...[
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: meals.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (ctx, index) {
                      final m = meals[index];
                      return ListTile(
                        leading: const Icon(Icons.restaurant_menu_rounded, color: AppColors.primary),
                        title: Text(m.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('${PersianDigits.format(m.items.length)} قلم ثبت‌شده'),
                        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                        onTap: () async {
                          Navigator.of(ctx).pop();
                          await FoodLogSheet.show(
                            context,
                            food: item,
                            mealId: m.id,
                            mealTitle: m.title,
                          );
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppDimensions.sm),
              ],
              FilledButton.icon(
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  final newMealId = await AddMealSheet.show(context, dateIso: targetIso);
                  if (newMealId != null && context.mounted) {
                    final createdMeals = await mealRepo.getMealsForDate(targetIso);
                    final meal = createdMeals.firstWhere((m) => m.id == newMealId, orElse: () => createdMeals.first);
                    if (context.mounted) {
                      await FoodLogSheet.show(
                        context,
                        food: item,
                        mealId: newMealId,
                        mealTitle: meal.title,
                      );
                    }
                  }
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('ایجاد وعده جدید و ثبت خوراکی'),
              ),
              const SizedBox(height: AppDimensions.sm),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedCategory = ref.watch(foodCategoryFilterProvider);
    final onlyFavorites = ref.watch(foodFavoritesOnlyProvider);
    final foodsAsync = ref.watch(foodsListProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.mealId != null
              ? 'افزودن به «${widget.mealTitle ?? "وعده"}»'
              : 'بانک خوراکی‌ها',
        ),
        actions: [
          IconButton(
            tooltip: 'جستجوی بارکد (آفلاین)',
            icon: const Icon(Icons.qr_code_2_rounded),
            onPressed: () async {
              final found = await BarcodeLookupDialog.show(context);
              if (found != null && context.mounted) {
                if (widget.mealId != null) {
                  final logged = await FoodLogSheet.show(
                    context,
                    food: found,
                    mealId: widget.mealId!,
                    mealTitle: widget.mealTitle ?? 'وعده',
                  );
                  if (logged == true && context.mounted) {
                    Navigator.of(context).pop();
                  }
                } else {
                  await _selectOrCreateMealAndLog(context, found);
                }
              }
            },
          ),
          if (widget.mealId != null) ...[
            IconButton(
              tooltip: 'ثبت متنی سریع',
              icon: const Icon(Icons.auto_fix_high_rounded),
              onPressed: () async {
                final added = await PersianNlQuickAddSheet.show(
                  context,
                  mealId: widget.mealId!,
                  mealTitle: widget.mealTitle ?? 'وعده',
                );
                if (added == true && context.mounted) {
                  Navigator.of(context).pop();
                }
              },
            ),
            IconButton(
              tooltip: AppStrings.quickAdd,
              icon: Icon(Icons.flash_on_rounded, color: AppColors.accentSaffron),
              onPressed: () async {
                final added = await QuickAddDialog.show(
                  context,
                  mealId: widget.mealId!,
                  mealTitle: widget.mealTitle ?? 'وعده',
                );
                if (added == true && context.mounted) {
                  Navigator.of(context).pop();
                }
              },
            ),
          ],
          IconButton(
            tooltip: AppStrings.addCustomFood,
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: () async {
              await context.push('/foods/custom/edit');
              ref.invalidate(foodsListProvider);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Input Bar
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.lg,
              vertical: AppDimensions.sm,
            ),
            child: TextField(
              controller: _searchController,
              onChanged: _onQueryChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: AppStrings.searchFoodHint,
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: _clearSearch,
                      )
                    : null,
              ),
            ),
          ),

          // Category and Filter Chips (Horizontal Scroll)
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppDimensions.lg),
              children: [
                // Favorites toggle chip
                FilterChip(
                  label: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.favorite_rounded, size: 16, color: Colors.redAccent),
                      SizedBox(width: 4),
                      Text(AppStrings.favorites),
                    ],
                  ),
                  selected: onlyFavorites,
                  onSelected: (selected) {
                    ref.read(foodFavoritesOnlyProvider.notifier).state = selected;
                  },
                ),
                const SizedBox(width: AppDimensions.sm),

                // All categories chip
                FilterChip(
                  label: const Text(AppStrings.allCategories),
                  selected: selectedCategory == null && !onlyFavorites,
                  onSelected: (selected) {
                    if (selected) {
                      ref.read(foodCategoryFilterProvider.notifier).state = null;
                      ref.read(foodFavoritesOnlyProvider.notifier).state = false;
                    }
                  },
                ),
                const SizedBox(width: AppDimensions.sm),

                // Food Category Chips (including custom)
                ...FoodCategory.values.map((category) {
                  final isSelected = selectedCategory == category && !onlyFavorites;
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: AppDimensions.sm),
                    child: FilterChip(
                      label: Text('${category.defaultEmoji} ${category.labelFa}'),
                      selected: isSelected,
                      onSelected: (selected) {
                        ref.read(foodFavoritesOnlyProvider.notifier).state = false;
                        ref.read(foodCategoryFilterProvider.notifier).state =
                            selected ? category : null;
                      },
                    ),
                  );
                }),
                // Hidden foods toggle chip (F-07)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: AppDimensions.sm),
                  child: FilterChip(
                    label: const Text('نمایش پنهان‌ها'),
                    selected: ref.watch(foodShowHiddenProvider),
                    onSelected: (sel) {
                      ref.read(foodShowHiddenProvider.notifier).state = sel;
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.xs),

          // Recent / Frequently Used Foods Strip (F-04)
          if (_searchController.text.trim().isEmpty && selectedCategory == null)
            ref.watch(recentFoodsProvider).when(
                  data: (recents) {
                    if (recents.isEmpty) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.lg,
                            vertical: 2,
                          ),
                          child: Text(
                            AppStrings.recentFoods,
                            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        SizedBox(
                          height: 40,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.lg,
                            ),
                            itemCount: recents.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 6),
                            itemBuilder: (ctx, i) {
                              final r = recents[i];
                              return ActionChip(
                                label: Text(
                                  '${r.food.emoji} ${r.food.nameFa}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                onPressed: () async {
                                  if (widget.mealId != null) {
                                    final logged = await FoodLogSheet.show(
                                      context,
                                      food: r,
                                      mealId: widget.mealId!,
                                      mealTitle: widget.mealTitle ?? 'وعده',
                                    );
                                    if (logged == true && context.mounted) {
                                      Navigator.of(context).pop();
                                    }
                                  } else {
                                    await _selectOrCreateMealAndLog(context, r);
                                  }
                                },
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: AppDimensions.xs),
                      ],
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
          const SizedBox(height: AppDimensions.xs),

          // Food List or Loading / Empty States (keep previous results visible while reloading)
          if (foodsAsync.isLoading && foodsAsync.hasValue)
            const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: Builder(
              builder: (context) {
                final foods = foodsAsync.valueOrNull;
                if (foods == null) {
                  if (foodsAsync.hasError) {
                    return Center(
                      child: Text('خطا در بارگذاری خوراکی‌ها: ${foodsAsync.error}'),
                    );
                  }
                  return const Center(child: CircularProgressIndicator());
                }
                if (foods.isEmpty) {
                  return _buildEmptyState(context);
                }
                return ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.lg,
                    vertical: AppDimensions.sm,
                  ),
                  itemCount: foods.length,
                  separatorBuilder: (context, index) => const SizedBox(height: AppDimensions.sm),
                  itemBuilder: (context, index) {
                    final item = foods[index];
                    return _buildFoodCard(context, item, isDark);
                  },
                );
              },
            ),
          ),
          // Multi-add Tray Bar (F-05)
          if (_tray.isNotEmpty && widget.mealId != null)
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.lg,
                  vertical: AppDimensions.sm,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 10,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${PersianDigits.toPersian(_tray.length)} خوراکی در سبد انتخاب شده',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _committingTray
                          ? null
                          : () => setState(() => _tray.clear()),
                      child: const Text('پاک کردن'),
                    ),
                    const SizedBox(width: 6),
                    FilledButton.icon(
                      onPressed: _committingTray ? null : _commitTray,
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('ثبت همه'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: _tray.isNotEmpty
          ? null
          : FloatingActionButton.extended(
        onPressed: () async {
          await context.push('/foods/custom/edit');
          ref.invalidate(foodsListProvider);
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          AppStrings.addCustomFood,
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildFoodCard(
    BuildContext context,
    FoodWithUnits item,
    bool isDark,
  ) {
    final food = item.food;

    // Nutrition summary text
    final defaultUnit = item.defaultUnit;
    final displayKcal = food.nutritionBasis == NutritionBasis.perUnit
        ? (defaultUnit?.kcalPerUnit ?? food.kcalPer100g)
        : food.kcalPer100g;
    final displayProtein = food.nutritionBasis == NutritionBasis.perUnit
        ? (defaultUnit?.proteinPerUnit ?? food.proteinPer100g)
        : food.proteinPer100g;
    final displayCarbs = food.nutritionBasis == NutritionBasis.perUnit
        ? (defaultUnit?.carbsPerUnit ?? food.carbsPer100g)
        : food.carbsPer100g;
    final displayFat = food.nutritionBasis == NutritionBasis.perUnit
        ? (defaultUnit?.fatPerUnit ?? food.fatPer100g)
        : food.fatPer100g;

    String calorieText = '';
    if (food.nutritionBasis == NutritionBasis.per100g) {
      calorieText = '${PersianDigits.formatCalories(displayKcal)} کالری در ۱۰۰ گرم';
    } else {
      calorieText = '${PersianDigits.formatCalories(displayKcal)} کالری در هر ${food.defaultUnitType.labelFa}';
    }

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        onTap: () async {
          if (widget.mealId != null) {
            final loggedAndClose = await FoodLogSheet.show(
              context,
              food: item,
              mealId: widget.mealId!,
              mealTitle: widget.mealTitle ?? 'وعده',
            );
            if (loggedAndClose == true && context.mounted) {
              Navigator.of(context).pop();
            }
          } else {
            await _selectOrCreateMealAndLog(context, item);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.md),
          child: Row(
            children: [
              // Emoji Circle
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : AppColors.cardLight,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                ),
                child: Center(
                  child: Text(
                    food.emoji,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.md),

              // Food Title & Nutrition Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            food.nameFa,
                            style: Theme.of(context).textTheme.titleSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (food.isCustom || food.hasOverride)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.secondaryLight,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              food.hasOverride ? 'نسخه من' : AppStrings.customFood,
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: AppColors.secondaryDark,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      calorieText,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 6),

                    // Macro Badges Row
                    Row(
                      children: [
                        _buildMacroBadge(
                          context,
                          label: 'پروتئین',
                          value: PersianDigits.formatMacro(displayProtein, showUnit: true),
                          color: AppColors.protein,
                          bgColor: isDark ? const Color(0xFF2A2842) : AppColors.proteinLight,
                        ),
                        const SizedBox(width: AppDimensions.xs),
                        _buildMacroBadge(
                          context,
                          label: 'کربوهیدرات',
                          value: PersianDigits.formatMacro(displayCarbs, showUnit: true),
                          color: AppColors.carbs,
                          bgColor: isDark ? const Color(0xFF383120) : AppColors.carbsLight,
                        ),
                        const SizedBox(width: AppDimensions.xs),
                        _buildMacroBadge(
                          context,
                          label: 'چربی',
                          value: PersianDigits.formatMacro(displayFat, showUnit: true),
                          color: AppColors.fat,
                          bgColor: isDark ? const Color(0xFF3D232A) : AppColors.fatLight,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Multi-add tray toggle (F-05)
              if (widget.mealId != null)
                IconButton(
                  tooltip: _tray.containsKey(food.id)
                      ? 'حذف از سبد'
                      : 'افزودن به سبد',
                  icon: Icon(
                    _tray.containsKey(food.id)
                        ? Icons.check_circle_rounded
                        : Icons.add_circle_outline_rounded,
                    color: _tray.containsKey(food.id)
                        ? AppColors.primary
                        : AppColors.textMutedLight,
                  ),
                  onPressed: () {
                    setState(() {
                      if (_tray.containsKey(food.id)) {
                        _tray.remove(food.id);
                      } else {
                        _tray[food.id] = item;
                      }
                    });
                  },
                ),

              // Favorite toggle button
              IconButton(
                icon: Icon(
                  food.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: food.isFavorite ? Colors.redAccent : AppColors.textMutedLight,
                ),
                onPressed: () async {
                  await ref
                      .read(foodRepositoryProvider)
                      .toggleFavorite(food.id, !food.isFavorite);
                  ref.invalidate(foodsListProvider);
                },
              ),

              // Seed/custom food override & hide menu (F-07)
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, size: 18),
                onSelected: (action) async {
                  if (action == 'override') {
                    await FoodOverrideDialog.show(context, item);
                  } else if (action == 'toggle_hide') {
                    await ref
                        .read(foodRepositoryProvider)
                        .toggleHidden(food.id, !food.isHidden);
                    ref.invalidate(foodsListProvider);
                    ref.invalidate(recentFoodsProvider);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'override',
                    child: Text('ویرایش مقدار برای من'),
                  ),
                  PopupMenuItem(
                    value: 'toggle_hide',
                    child: Text(
                      food.isHidden ? 'نمایش مجدد در جستجو' : 'پنهان کردن از جستجو',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMacroBadge(
    BuildContext context, {
    required String label,
    required String value,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        value,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.xxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: AppDimensions.xl),
          const Text('🐹', style: TextStyle(fontSize: 56)),
          const SizedBox(height: AppDimensions.md),
          Text(
            AppStrings.noSearchResults,
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppDimensions.xs),
          Text(
            AppStrings.noSearchResultsHint,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppDimensions.xl),
          ElevatedButton.icon(
            onPressed: () async {
              await context.push('/foods/custom/edit');
              ref.invalidate(foodsListProvider);
            },
            icon: const Icon(Icons.add_rounded),
            label: const Text(AppStrings.addCustomFood),
          ),
        ],
      ),
    );
  }
}

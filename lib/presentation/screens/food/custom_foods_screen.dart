import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/food_models.dart';
import 'package:spoonful/presentation/state/food_providers.dart';
import 'package:spoonful/presentation/widgets/hamster/hamster_mascot.dart';

class CustomFoodsScreen extends ConsumerWidget {
  const CustomFoodsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customFoodsAsync = ref.watch(customFoodsListProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('خوراکی‌های من'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'به‌روزرسانی',
              onPressed: () => ref.invalidate(customFoodsListProvider),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            await context.push('/foods/custom/edit');
            ref.invalidate(customFoodsListProvider);
            ref.invalidate(foodsListProvider);
          },
          icon: const Icon(Icons.add_rounded),
          label: const Text(
            AppStrings.addCustomFood,
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        body: customFoodsAsync.when(
          data: (foods) {
            if (foods.isEmpty) {
              return _buildEmptyState(context, isDark, ref);
            }

            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(customFoodsListProvider);
                await ref.read(customFoodsListProvider.future);
              },
              child: ListView.separated(
                padding: const EdgeInsets.only(
                  left: AppDimensions.md,
                  right: AppDimensions.md,
                  top: AppDimensions.md,
                  bottom: 88,
                ),
                itemCount: foods.length,
                separatorBuilder: (_, __) => const SizedBox(height: AppDimensions.sm),
                itemBuilder: (context, index) {
                  final item = foods[index];
                  return _buildFoodCard(context, ref, item, isDark);
                },
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.xl),
              child: Text(
                'خطا در بارگذاری خوراکی‌های سفارشی: $err',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isDark, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const HamsterMascot(
              mood: HamsterMood.satisfied,
              size: 110,
              showSpeechBubble: false,
            ),
            const SizedBox(height: AppDimensions.lg),
            Text(
              'هنوز خوراکی سفارشی ثبت نکرده‌اید',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.xs),
            Text(
              'می‌توانید غذاها و دستورپخت‌های خانگی خود را با کالری و ماکروهای دقیق اینجا اضافه کنید.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.xl),
            FilledButton.icon(
              onPressed: () async {
                await context.push('/foods/custom/edit');
                ref.invalidate(customFoodsListProvider);
                ref.invalidate(foodsListProvider);
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text(AppStrings.addCustomFood),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFoodCard(
    BuildContext context,
    WidgetRef ref,
    FoodWithUnits item,
    bool isDark,
  ) {
    final food = item.food;
    final kcalStr = food.kcalPer100g != null
        ? PersianDigits.toPersian('${food.kcalPer100g!.round()}')
        : '۰';
    final pStr = food.proteinPer100g != null
        ? PersianDigits.toPersian(food.proteinPer100g!.toStringAsFixed(1))
        : '۰';
    final cStr = food.carbsPer100g != null
        ? PersianDigits.toPersian(food.carbsPer100g!.toStringAsFixed(1))
        : '۰';
    final fStr = food.fatPer100g != null
        ? PersianDigits.toPersian(food.fatPer100g!.toStringAsFixed(1))
        : '۰';

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        side: BorderSide(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        onTap: () async {
          await context.push('/foods/custom/edit', extra: item);
          ref.invalidate(customFoodsListProvider);
          ref.invalidate(foodsListProvider);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.md,
            vertical: AppDimensions.sm,
          ),
          child: Row(
            children: [
              // Emoji leading
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                ),
                child: Text(
                  food.emoji.isNotEmpty ? food.emoji : food.category.defaultEmoji,
                  style: const TextStyle(fontSize: 22),
                ),
              ),
              const SizedBox(width: AppDimensions.md),

              // Title and macros
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            food.nameFa,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (food.isHidden) ...[
                          const SizedBox(width: AppDimensions.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.grey.shade800
                                  : Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'مخفی',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$kcalStr ${AppStrings.kcalUnit} • پ: $pStr • ک: $cStr • چ: $fStr',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),

              // Actions: Toggle hidden, Delete
              IconButton(
                icon: Icon(
                  food.isHidden
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                  color: food.isHidden
                      ? (isDark ? Colors.grey.shade600 : Colors.grey.shade400)
                      : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                ),
                tooltip: food.isHidden ? 'نمایش در جستجو' : 'مخفی کردن از جستجو',
                onPressed: () async {
                  final repo = ref.read(foodRepositoryProvider);
                  await repo.toggleHidden(food.id, !food.isHidden);
                  ref.invalidate(customFoodsListProvider);
                  ref.invalidate(foodsListProvider);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).clearSnackBars();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          food.isHidden
                              ? '«${food.nameFa}» در جستجو نمایش داده می‌شود.'
                              : '«${food.nameFa}» از جستجو مخفی شد.',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: Colors.redAccent,
                ),
                tooltip: 'حذف',
                onPressed: () => _confirmDelete(context, ref, food),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    FoodEntity food,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حذف خوراکی سفارشی'),
          content: Text('آیا مطمئنید می‌خواهید خوراکی «${food.nameFa}» را حذف کنید؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      final repo = ref.read(foodRepositoryProvider);
      await repo.deleteFood(food.id);
      ref.invalidate(customFoodsListProvider);
      ref.invalidate(foodsListProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('«${food.nameFa}» حذف شد.'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }
}

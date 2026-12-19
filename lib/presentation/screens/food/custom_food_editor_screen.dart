import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/food_models.dart';
import 'package:spoonful/domain/services/nutrition_calculator.dart';
import 'package:spoonful/presentation/state/food_providers.dart';

class CustomFoodEditorScreen extends ConsumerStatefulWidget {
  final FoodWithUnits? initialFood;

  const CustomFoodEditorScreen({
    super.key,
    this.initialFood,
  });

  @override
  ConsumerState<CustomFoodEditorScreen> createState() => _CustomFoodEditorScreenState();
}

class _CustomFoodEditorScreenState extends ConsumerState<CustomFoodEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _emojiController;
  late TextEditingController _kcalController;
  late TextEditingController _proteinController;
  late TextEditingController _carbsController;
  late TextEditingController _fatController;

  late FoodCategory _selectedCategory;
  late FoodUnitType _selectedDefaultUnit;
  late NutritionBasis _selectedBasis;

  final List<FoodUnitEntity> _additionalUnits = [];
  String? _macroWarningHint;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialFood?.food;

    _nameController = TextEditingController(text: initial?.nameFa ?? '');
    _emojiController = TextEditingController(text: initial?.emoji ?? '🥗');
    _kcalController = TextEditingController(
      text: initial?.kcalPer100g != null
          ? PersianDigits.toPersian(initial!.kcalPer100g!.round().toString())
          : '',
    );
    _proteinController = TextEditingController(
      text: initial?.proteinPer100g != null
          ? PersianDigits.toPersian(initial!.proteinPer100g!.toString())
          : '',
    );
    _carbsController = TextEditingController(
      text: initial?.carbsPer100g != null
          ? PersianDigits.toPersian(initial!.carbsPer100g!.toString())
          : '',
    );
    _fatController = TextEditingController(
      text: initial?.fatPer100g != null
          ? PersianDigits.toPersian(initial!.fatPer100g!.toString())
          : '',
    );

    _selectedCategory = initial?.category ?? FoodCategory.custom;
    _selectedDefaultUnit = initial?.defaultUnitType ?? FoodUnitType.gram;
    _selectedBasis = initial?.nutritionBasis ?? NutritionBasis.per100g;

    if (widget.initialFood != null) {
      _additionalUnits.addAll(
        widget.initialFood!.units
            .where((u) => u.unitType != _selectedDefaultUnit),
      );
    }

    _kcalController.addListener(_onMacroInputsChanged);
    _proteinController.addListener(_onMacroInputsChanged);
    _carbsController.addListener(_onMacroInputsChanged);
    _fatController.addListener(_onMacroInputsChanged);

    _onMacroInputsChanged();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emojiController.dispose();
    _kcalController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  void _onMacroInputsChanged() {
    final kcal = PersianDigits.parseDouble(_kcalController.text) ?? 0;
    final protein = PersianDigits.parseDouble(_proteinController.text) ?? 0;
    final carbs = PersianDigits.parseDouble(_carbsController.text) ?? 0;
    final fat = PersianDigits.parseDouble(_fatController.text) ?? 0;

    final hint = NutritionCalculator.checkMacroConsistency(
      kcal: kcal,
      proteinG: protein,
      carbsG: carbs,
      fatG: fat,
    );

    if (hint != _macroWarningHint) {
      setState(() {
        _macroWarningHint = hint;
      });
    }
  }

  Future<void> _saveFood() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final emoji = _emojiController.text.trim().isNotEmpty ? _emojiController.text.trim() : '🥄';
    final kcal = PersianDigits.parseDouble(_kcalController.text);
    final protein = PersianDigits.parseDouble(_proteinController.text);
    final carbs = PersianDigits.parseDouble(_carbsController.text);
    final fat = PersianDigits.parseDouble(_fatController.text);

    final foodEntity = FoodEntity(
      id: widget.initialFood?.food.id ?? 0,
      nameFa: name,
      category: _selectedCategory,
      defaultUnitType: _selectedDefaultUnit,
      nutritionBasis: _selectedBasis,
      kcalPer100g: kcal,
      proteinPer100g: protein,
      carbsPer100g: carbs,
      fatPer100g: fat,
      emoji: emoji,
      isCustom: true,
      isFavorite: widget.initialFood?.food.isFavorite ?? false,
      isHidden: false,
      verified: true,
      createdAt: widget.initialFood?.food.createdAt ?? DateTime.now(),
    );

    // Build units list (ensure default unit is included without duplicates)
    final units = _additionalUnits
        .where((u) => u.unitType != _selectedDefaultUnit)
        .toList();
    final existingDefault = widget.initialFood?.units
        .where((u) => u.unitType == _selectedDefaultUnit)
        .firstOrNull;
    units.add(
      FoodUnitEntity(
        id: 0,
        foodId: foodEntity.id,
        unitType: _selectedDefaultUnit,
        gramsPerUnit: _selectedDefaultUnit == FoodUnitType.gram
            ? 1.0
            : existingDefault?.gramsPerUnit,
        kcalPerUnit: _selectedBasis == NutritionBasis.perUnit ? kcal : null,
        proteinPerUnit: _selectedBasis == NutritionBasis.perUnit ? protein : null,
        carbsPerUnit: _selectedBasis == NutritionBasis.perUnit ? carbs : null,
        fatPerUnit: _selectedBasis == NutritionBasis.perUnit ? fat : null,
      ),
    );

    final repo = ref.read(foodRepositoryProvider);
    await repo.saveCustomFood(food: foodEntity, units: units);

    ref.invalidate(foodsListProvider);
    ref.invalidate(customFoodsListProvider);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'خوراکی «$name» ذخیره شد.',
            textDirection: TextDirection.rtl,
          ),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop();
    }
  }

  Future<void> _showAddUnitDialog() async {
    final existingTypes = {
      _selectedDefaultUnit,
      ..._additionalUnits.map((u) => u.unitType),
    };
    final availableTypes = FoodUnitType.values
        .where((u) => !existingTypes.contains(u))
        .toList();
    if (availableTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('همه واحدهای مصرف اضافه شده‌اند.')),
      );
      return;
    }

    FoodUnitType newUnitType = availableTypes.first;
    final gramsController = TextEditingController();

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogCtx) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: const Text('افزودن واحد مصرف'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<FoodUnitType>(
                      initialValue: newUnitType,
                      decoration: const InputDecoration(labelText: 'نوع واحد'),
                      items: availableTypes.map((u) {
                        return DropdownMenuItem(
                          value: u,
                          child: Text(u.labelFa),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => newUnitType = val);
                        }
                      },
                    ),
                    const SizedBox(height: AppDimensions.md),
                    TextField(
                      controller: gramsController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'وزن تقریبی این واحد به گرم (اختیاری)',
                        hintText: 'مثلاً ۲۰',
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogCtx).pop(),
                    child: const Text(AppStrings.cancel),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      final grams = PersianDigits.parseDouble(gramsController.text);
                      setState(() {
                        _additionalUnits.removeWhere((u) => u.unitType == newUnitType);
                        _additionalUnits.add(
                          FoodUnitEntity(
                            id: 0,
                            foodId: widget.initialFood?.food.id ?? 0,
                            unitType: newUnitType,
                            gramsPerUnit: grams,
                          ),
                        );
                      });
                      Navigator.of(dialogCtx).pop();
                    },
                    child: const Text(AppStrings.confirm),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      gramsController.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.initialFood == null ? AppStrings.addCustomFood : 'ویرایش خوراکی',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Nutrition Basis Toggle (Per 100g vs Per Unit)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.nutritionBasis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppDimensions.sm),
                      SegmentedButton<NutritionBasis>(
                        segments: const [
                          ButtonSegment(
                            value: NutritionBasis.per100g,
                            label: Text(AppStrings.basisPer100g),
                            icon: Icon(Icons.scale_rounded),
                          ),
                          ButtonSegment(
                            value: NutritionBasis.perUnit,
                            label: Text(AppStrings.basisPerUnit),
                            icon: Icon(Icons.restaurant_rounded),
                          ),
                        ],
                        selected: {_selectedBasis},
                        onSelectionChanged: (newSelection) {
                          setState(() {
                            _selectedBasis = newSelection.first;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.md),

              // Basic Info Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          // Emoji selector / field
                          SizedBox(
                            width: 64,
                            child: TextFormField(
                              controller: _emojiController,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 24),
                              decoration: const InputDecoration(
                                labelText: 'آیکون',
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppDimensions.md),
                          // Food Name
                          Expanded(
                            child: TextFormField(
                              controller: _nameController,
                              decoration: const InputDecoration(
                                labelText: AppStrings.foodName,
                                hintText: AppStrings.foodNameHint,
                              ),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'لطفاً نام خوراکی را بنویسید.';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.md),

                      // Category Dropdown
                      DropdownButtonFormField<FoodCategory>(
                        initialValue: _selectedCategory,
                        decoration: const InputDecoration(labelText: 'دسته‌بندی خوراکی'),
                        items: FoodCategory.values.map((cat) {
                          return DropdownMenuItem(
                            value: cat,
                            child: Text('${cat.defaultEmoji} ${cat.labelFa}'),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedCategory = val);
                          }
                        },
                      ),
                      const SizedBox(height: AppDimensions.md),

                      // Default Unit Dropdown
                      DropdownButtonFormField<FoodUnitType>(
                        initialValue: _selectedDefaultUnit,
                        decoration: const InputDecoration(labelText: AppStrings.defaultUnit),
                        items: FoodUnitType.values.map((u) {
                          return DropdownMenuItem(
                            value: u,
                            child: Text(u.labelFa),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedDefaultUnit = val);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.md),

              // Nutrition Values Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedBasis == NutritionBasis.per100g
                            ? 'ارزش غذایی در ۱۰۰ گرم:'
                            : 'ارزش غذایی در هر ${_selectedDefaultUnit.labelFa}:',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppDimensions.md),

                      // Calories field
                      TextFormField(
                        controller: _kcalController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'کالری کل (کیلوکالری)',
                          prefixIcon: Icon(Icons.local_fire_department_rounded, color: AppColors.primary),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'لطفاً مقدار کالری را وارد کنید.';
                          }
                          final parsed = PersianDigits.parseDouble(val);
                          if (parsed == null || parsed < 0) {
                            return AppStrings.invalidNumber;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppDimensions.md),

                      // Macros Row: Protein, Carbs, Fat
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _proteinController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'پروتئین (گرم)',
                                labelStyle: TextStyle(color: AppColors.protein),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppDimensions.sm),
                          Expanded(
                            child: TextFormField(
                              controller: _carbsController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'کربوهیدرات (گرم)',
                                labelStyle: TextStyle(color: AppColors.carbs),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppDimensions.sm),
                          Expanded(
                            child: TextFormField(
                              controller: _fatController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'چربی (گرم)',
                                labelStyle: TextStyle(color: AppColors.fat),
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Soft Macro Warning Banner (Non-blocking)
                      if (_macroWarningHint != null) ...[
                        const SizedBox(height: AppDimensions.md),
                        Container(
                          padding: const EdgeInsets.all(AppDimensions.md),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF332A15) : AppColors.hintSoftBg,
                            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                            border: Border.all(
                              color: AppColors.warning.withValues(alpha: 0.5),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.lightbulb_outline_rounded,
                                color: AppColors.warning,
                                size: 22,
                              ),
                              const SizedBox(width: AppDimensions.sm),
                              Expanded(
                                child: Text(
                                  _macroWarningHint!,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: isDark
                                            ? const Color(0xFFFFD54F)
                                            : const Color(0xFF8D6E00),
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.md),

              // Additional Units Section
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'واحدهای مصرف اضافی:',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          TextButton.icon(
                            onPressed: _showAddUnitDialog,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('افزودن واحد'),
                          ),
                        ],
                      ),
                      if (_additionalUnits.isEmpty)
                        Text(
                          'علاوه بر گرم، می‌توانید قاشق، عدد، تکه یا اندازه‌های کوچک/متوسط/بزرگ به این خوراکی اضافه کنید.',
                          style: Theme.of(context).textTheme.bodySmall,
                        )
                      else
                        Wrap(
                          spacing: AppDimensions.sm,
                          runSpacing: AppDimensions.xs,
                          children: _additionalUnits.map((u) {
                            String label = u.unitType.labelFa;
                            if (u.gramsPerUnit != null) {
                              label += ' (${PersianDigits.formatQuantity(u.gramsPerUnit)} گرم)';
                            }
                            return Chip(
                              label: Text(label),
                              onDeleted: () {
                                setState(() {
                                  _additionalUnits.remove(u);
                                });
                              },
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.xl),

              // Save Button
              ElevatedButton.icon(
                onPressed: _saveFood,
                icon: const Icon(Icons.check_rounded),
                label: const Text(AppStrings.saveFood),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

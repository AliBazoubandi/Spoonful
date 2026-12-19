import 'package:spoonful/core/l10n/app_strings.dart';

/// Available food unit types
enum FoodUnitType {
  gram,
  tablespoon,
  teaspoon,
  servingSpoon,
  sizeS,
  sizeM,
  sizeL,
  piece;

  String get labelFa {
    switch (this) {
      case FoodUnitType.gram:
        return AppStrings.unitGram;
      case FoodUnitType.tablespoon:
        return AppStrings.unitTablespoon;
      case FoodUnitType.teaspoon:
        return AppStrings.unitTeaspoon;
      case FoodUnitType.servingSpoon:
        return AppStrings.unitServingSpoon;
      case FoodUnitType.sizeS:
        return AppStrings.unitSizeS;
      case FoodUnitType.sizeM:
        return AppStrings.unitSizeM;
      case FoodUnitType.sizeL:
        return AppStrings.unitSizeL;
      case FoodUnitType.piece:
        return AppStrings.unitPiece;
    }
  }

  bool get isSpoon =>
      this == FoodUnitType.tablespoon ||
      this == FoodUnitType.teaspoon ||
      this == FoodUnitType.servingSpoon;

  bool get isSize =>
      this == FoodUnitType.sizeS ||
      this == FoodUnitType.sizeM ||
      this == FoodUnitType.sizeL;

  static FoodUnitType fromString(String val) {
    return FoodUnitType.values.firstWhere(
      (e) => e.name.toLowerCase() == val.toLowerCase(),
      orElse: () => FoodUnitType.gram,
    );
  }

  static FoodUnitType? tryFromString(String? val) {
    if (val == null) return null;
    for (final e in FoodUnitType.values) {
      if (e.name.toLowerCase() == val.toLowerCase()) return e;
    }
    return null;
  }
}

/// Basis of nutrition calculation
enum NutritionBasis {
  per100g,
  perUnit;

  String get labelFa {
    switch (this) {
      case NutritionBasis.per100g:
        return AppStrings.basisPer100g;
      case NutritionBasis.perUnit:
        return AppStrings.basisPerUnit;
    }
  }

  static NutritionBasis fromString(String val) {
    return NutritionBasis.values.firstWhere(
      (e) => e.name.toLowerCase() == val.toLowerCase(),
      orElse: () => NutritionBasis.per100g,
    );
  }
}

/// Categories of Iranian foods
enum FoodCategory {
  breads,
  riceGrains,
  khoreshMain,
  proteinDairy,
  vegetablesSides,
  fruits,
  nutsSweetsDrinks,
  custom;

  String get labelFa {
    switch (this) {
      case FoodCategory.breads:
        return AppStrings.catBreads;
      case FoodCategory.riceGrains:
        return AppStrings.catRiceGrains;
      case FoodCategory.khoreshMain:
        return AppStrings.catKhoreshMain;
      case FoodCategory.proteinDairy:
        return AppStrings.catProteinDairy;
      case FoodCategory.vegetablesSides:
        return AppStrings.catVegetablesSides;
      case FoodCategory.fruits:
        return AppStrings.catFruits;
      case FoodCategory.nutsSweetsDrinks:
        return AppStrings.catNutsSweetsDrinks;
      case FoodCategory.custom:
        return AppStrings.catCustom;
    }
  }

  String get defaultEmoji {
    switch (this) {
      case FoodCategory.breads:
        return '🥖';
      case FoodCategory.riceGrains:
        return '🍚';
      case FoodCategory.khoreshMain:
        return '🍲';
      case FoodCategory.proteinDairy:
        return '🍳';
      case FoodCategory.vegetablesSides:
        return '🥗';
      case FoodCategory.fruits:
        return '🍎';
      case FoodCategory.nutsSweetsDrinks:
        return '☕';
      case FoodCategory.custom:
        return '🥄';
    }
  }

  static FoodCategory fromString(String val) {
    return FoodCategory.values.firstWhere(
      (e) => e.name.toLowerCase() == val.toLowerCase(),
      orElse: () => FoodCategory.custom,
    );
  }
}

/// Calculated nutrition container
class NutritionValues {
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final double? grams;
  final String? warning;

  const NutritionValues({
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.grams,
    this.warning,
  });

  NutritionValues copyWith({
    double? kcal,
    double? protein,
    double? carbs,
    double? fat,
    double? grams,
    String? warning,
  }) {
    return NutritionValues(
      kcal: kcal ?? this.kcal,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      grams: grams ?? this.grams,
      warning: warning ?? this.warning,
    );
  }
}

/// Domain Food model
class FoodEntity {
  final int id;
  final String nameFa;
  final String? nameFaNorm;
  final String? seedKey;
  final String? source;
  final FoodCategory category;
  final FoodUnitType defaultUnitType;
  final NutritionBasis nutritionBasis;
  final double? kcalPer100g;
  final double? proteinPer100g;
  final double? carbsPer100g;
  final double? fatPer100g;
  final String emoji;
  final bool isCustom;
  final bool isFavorite;
  final bool isHidden;
  final bool verified;
  final bool hasOverride;
  final DateTime createdAt;

  const FoodEntity({
    required this.id,
    required this.nameFa,
    this.nameFaNorm,
    this.seedKey,
    this.source,
    required this.category,
    required this.defaultUnitType,
    required this.nutritionBasis,
    this.kcalPer100g,
    this.proteinPer100g,
    this.carbsPer100g,
    this.fatPer100g,
    required this.emoji,
    required this.isCustom,
    required this.isFavorite,
    required this.isHidden,
    required this.verified,
    this.hasOverride = false,
    required this.createdAt,
  });

  FoodEntity copyWith({
    int? id,
    String? nameFa,
    String? nameFaNorm,
    String? seedKey,
    String? source,
    FoodCategory? category,
    FoodUnitType? defaultUnitType,
    NutritionBasis? nutritionBasis,
    double? kcalPer100g,
    double? proteinPer100g,
    double? carbsPer100g,
    double? fatPer100g,
    String? emoji,
    bool? isCustom,
    bool? isFavorite,
    bool? isHidden,
    bool? verified,
    bool? hasOverride,
    DateTime? createdAt,
  }) {
    return FoodEntity(
      id: id ?? this.id,
      nameFa: nameFa ?? this.nameFa,
      nameFaNorm: nameFaNorm ?? this.nameFaNorm,
      seedKey: seedKey ?? this.seedKey,
      source: source ?? this.source,
      category: category ?? this.category,
      defaultUnitType: defaultUnitType ?? this.defaultUnitType,
      nutritionBasis: nutritionBasis ?? this.nutritionBasis,
      kcalPer100g: kcalPer100g ?? this.kcalPer100g,
      proteinPer100g: proteinPer100g ?? this.proteinPer100g,
      carbsPer100g: carbsPer100g ?? this.carbsPer100g,
      fatPer100g: fatPer100g ?? this.fatPer100g,
      emoji: emoji ?? this.emoji,
      isCustom: isCustom ?? this.isCustom,
      isFavorite: isFavorite ?? this.isFavorite,
      isHidden: isHidden ?? this.isHidden,
      verified: verified ?? this.verified,
      hasOverride: hasOverride ?? this.hasOverride,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Domain Food Unit model
class FoodUnitEntity {
  final int id;
  final int foodId;
  final FoodUnitType unitType;
  final double? gramsPerUnit;
  final double? kcalPerUnit;
  final double? proteinPerUnit;
  final double? carbsPerUnit;
  final double? fatPerUnit;

  const FoodUnitEntity({
    required this.id,
    required this.foodId,
    required this.unitType,
    this.gramsPerUnit,
    this.kcalPerUnit,
    this.proteinPerUnit,
    this.carbsPerUnit,
    this.fatPerUnit,
  });

  FoodUnitEntity copyWith({
    int? id,
    int? foodId,
    FoodUnitType? unitType,
    double? gramsPerUnit,
    double? kcalPerUnit,
    double? proteinPerUnit,
    double? carbsPerUnit,
    double? fatPerUnit,
  }) {
    return FoodUnitEntity(
      id: id ?? this.id,
      foodId: foodId ?? this.foodId,
      unitType: unitType ?? this.unitType,
      gramsPerUnit: gramsPerUnit ?? this.gramsPerUnit,
      kcalPerUnit: kcalPerUnit ?? this.kcalPerUnit,
      proteinPerUnit: proteinPerUnit ?? this.proteinPerUnit,
      carbsPerUnit: carbsPerUnit ?? this.carbsPerUnit,
      fatPerUnit: fatPerUnit ?? this.fatPerUnit,
    );
  }
}

/// Food with its associated units
class FoodWithUnits {
  final FoodEntity food;
  final List<FoodUnitEntity> units;

  const FoodWithUnits({
    required this.food,
    required this.units,
  });

  FoodUnitEntity? get defaultUnit {
    return units.firstWhere(
      (u) => u.unitType == food.defaultUnitType,
      orElse: () => units.isNotEmpty
          ? units.first
          : FoodUnitEntity(
              id: 0,
              foodId: food.id,
              unitType: food.defaultUnitType,
            ),
    );
  }

  FoodUnitEntity? getUnit(FoodUnitType type) {
    for (final u in units) {
      if (u.unitType == type) return u;
    }
    return null;
  }
}

import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/food_models.dart';

/// Represents a single food item logged within a meal.
/// Contains snapshotted nutritional values so historical records never change.
class MealItemEntity {
  final int id;
  final int mealId;
  final int? foodId;
  final String foodNameSnapshot;
  final double quantity;
  final String unitType;
  final double? grams;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final DateTime createdAt;

  const MealItemEntity({
    required this.id,
    required this.mealId,
    this.foodId,
    required this.foodNameSnapshot,
    required this.quantity,
    required this.unitType,
    this.grams,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.createdAt,
  });

  /// The parsed FoodUnitType if valid, or null
  FoodUnitType? get parsedUnitType => FoodUnitType.tryFromString(unitType);

  /// Persian label for the unit
  String get unitLabel {
    final parsed = parsedUnitType;
    if (parsed != null) {
      return parsed.labelFa;
    }
    return unitType;
  }

  /// Formatted quantity in Persian digits
  String get formattedQuantity => PersianDigits.formatQuantity(quantity);

  /// Display string combining quantity and unit (e.g. «۲ قاشق غذاخوری»)
  String get formattedQuantityWithUnit => '$formattedQuantity $unitLabel';

  /// Formatted calories string (e.g. «۱۸۰ کیلوکالری»)
  String get formattedKcal => PersianDigits.formatCalories(kcal, showUnit: true);

  /// Formatted grams string if available (e.g. «۷۵ گرم»)
  String? get formattedGrams =>
      grams != null ? PersianDigits.formatMacro(grams!, showUnit: true) : null;

  MealItemEntity copyWith({
    int? id,
    int? mealId,
    int? foodId,
    String? foodNameSnapshot,
    double? quantity,
    String? unitType,
    double? grams,
    double? kcal,
    double? protein,
    double? carbs,
    double? fat,
    DateTime? createdAt,
  }) {
    return MealItemEntity(
      id: id ?? this.id,
      mealId: mealId ?? this.mealId,
      foodId: foodId ?? this.foodId,
      foodNameSnapshot: foodNameSnapshot ?? this.foodNameSnapshot,
      quantity: quantity ?? this.quantity,
      unitType: unitType ?? this.unitType,
      grams: grams ?? this.grams,
      kcal: kcal ?? this.kcal,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Represents a meal slot for a specific day with all its logged items.
class MealEntity {
  final int id;
  final String date; // ISO YYYY-MM-DD
  final String title;
  final int sortOrder;
  final String? time; // e.g. "08:30"
  final DateTime createdAt;
  final List<MealItemEntity> items;

  const MealEntity({
    required this.id,
    required this.date,
    required this.title,
    this.sortOrder = 0,
    this.time,
    required this.createdAt,
    this.items = const [],
  });

  /// Total calories in this meal
  double get totalKcal => items.fold(0.0, (sum, item) => sum + item.kcal);

  /// Total protein in grams
  double get totalProtein => items.fold(0.0, (sum, item) => sum + item.protein);

  /// Total carbs in grams
  double get totalCarbs => items.fold(0.0, (sum, item) => sum + item.carbs);

  /// Total fat in grams
  double get totalFat => items.fold(0.0, (sum, item) => sum + item.fat);

  /// Total calculated grams (if items have gram values)
  double get totalGrams =>
      items.fold(0.0, (sum, item) => sum + (item.grams ?? 0.0));

  /// Count of logged items
  int get itemCount => items.length;

  /// Formatted total calories in Persian digits
  String get formattedTotalKcal =>
      PersianDigits.formatCalories(totalKcal, showUnit: true);

  /// Formatted total calories short (just numbers + کالری)
  String get formattedTotalKcalShort =>
      '${PersianDigits.toPersian(totalKcal.round())} کالری';

  MealEntity copyWith({
    int? id,
    String? date,
    String? title,
    int? sortOrder,
    String? time,
    DateTime? createdAt,
    List<MealItemEntity>? items,
  }) {
    return MealEntity(
      id: id ?? this.id,
      date: date ?? this.date,
      title: title ?? this.title,
      sortOrder: sortOrder ?? this.sortOrder,
      time: time ?? this.time,
      createdAt: createdAt ?? this.createdAt,
      items: items ?? this.items,
    );
  }
}

/// Represents a previously used meal title for quick suggestion chips.
class MealTitleHistoryEntity {
  final String title;
  final int useCount;
  final DateTime lastUsedAt;

  const MealTitleHistoryEntity({
    required this.title,
    required this.useCount,
    required this.lastUsedAt,
  });
}

/// Aggregated totals for a day across all meals
class DailyTotals {
  final double totalKcal;
  final double totalProtein;
  final double totalCarbs;
  final double totalFat;
  final double totalGrams;
  final int mealCount;
  final int itemCount;

  const DailyTotals({
    this.totalKcal = 0.0,
    this.totalProtein = 0.0,
    this.totalCarbs = 0.0,
    this.totalFat = 0.0,
    this.totalGrams = 0.0,
    this.mealCount = 0,
    this.itemCount = 0,
  });

  static const zero = DailyTotals();

  factory DailyTotals.fromMeals(List<MealEntity> meals) {
    double kcal = 0.0;
    double protein = 0.0;
    double carbs = 0.0;
    double fat = 0.0;
    double grams = 0.0;
    int items = 0;

    for (final m in meals) {
      kcal += m.totalKcal;
      protein += m.totalProtein;
      carbs += m.totalCarbs;
      fat += m.totalFat;
      grams += m.totalGrams;
      items += m.itemCount;
    }

    return DailyTotals(
      totalKcal: kcal,
      totalProtein: protein,
      totalCarbs: carbs,
      totalFat: fat,
      totalGrams: grams,
      mealCount: meals.length,
      itemCount: items,
    );
  }

  String get formattedKcal => PersianDigits.formatCalories(totalKcal, showUnit: true);
  String get formattedProtein => PersianDigits.formatMacro(totalProtein, showUnit: true);
  String get formattedCarbs => PersianDigits.formatMacro(totalCarbs, showUnit: true);
  String get formattedFat => PersianDigits.formatMacro(totalFat, showUnit: true);
}


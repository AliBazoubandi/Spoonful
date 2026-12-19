import 'package:spoonful/core/utils/persian_digits.dart';

class MealTemplateItemEntity {
  final int id;
  final int templateId;
  final int? foodId;
  final String foodNameSnapshot;
  final double quantity;
  final String unitType;
  final double? grams;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;

  const MealTemplateItemEntity({
    required this.id,
    required this.templateId,
    this.foodId,
    required this.foodNameSnapshot,
    required this.quantity,
    required this.unitType,
    this.grams,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
  });
}

class MealTemplateEntity {
  final int id;
  final String name;
  final int useCount;
  final DateTime? lastUsedAt;
  final DateTime createdAt;
  final List<MealTemplateItemEntity> items;

  const MealTemplateEntity({
    required this.id,
    required this.name,
    this.useCount = 0,
    this.lastUsedAt,
    required this.createdAt,
    this.items = const [],
  });

  double get totalKcal => items.fold(0.0, (s, i) => s + i.kcal);
  double get totalProtein => items.fold(0.0, (s, i) => s + i.protein);
  double get totalCarbs => items.fold(0.0, (s, i) => s + i.carbs);
  double get totalFat => items.fold(0.0, (s, i) => s + i.fat);

  String get formattedTotalKcal =>
      PersianDigits.formatCalories(totalKcal, showUnit: true);
}

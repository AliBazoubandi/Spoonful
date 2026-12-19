import 'package:drift/drift.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/domain/models/meal_models.dart';
import 'package:spoonful/domain/models/template_models.dart';

class TemplateRepository {
  final AppDatabase db;

  TemplateRepository(this.db);

  Stream<List<MealTemplateEntity>> watchTemplates() {
    final query = (db.select(db.mealTemplates)
          ..orderBy([
            (t) => OrderingTerm.desc(t.useCount),
            (t) => OrderingTerm.desc(t.lastUsedAt),
            (t) => OrderingTerm.desc(t.createdAt),
          ]))
        .join([
      leftOuterJoin(
        db.mealTemplateItems,
        db.mealTemplateItems.templateId.equalsExp(db.mealTemplates.id),
      ),
    ]);

    return query.watch().map(_mapRows);
  }

  Future<List<MealTemplateEntity>> getTemplates() async {
    final query = (db.select(db.mealTemplates)
          ..orderBy([
            (t) => OrderingTerm.desc(t.useCount),
            (t) => OrderingTerm.desc(t.createdAt),
          ]))
        .join([
      leftOuterJoin(
        db.mealTemplateItems,
        db.mealTemplateItems.templateId.equalsExp(db.mealTemplates.id),
      ),
    ]);

    return _mapRows(await query.get());
  }

  List<MealTemplateEntity> _mapRows(List<TypedResult> rows) {
    final map = <int, MealTemplate>{};
    final itemsMap = <int, List<MealTemplateItemEntity>>{};

    for (final row in rows) {
      final t = row.readTable(db.mealTemplates);
      map[t.id] = t;

      final item = row.readTableOrNull(db.mealTemplateItems);
      if (item != null) {
        itemsMap.putIfAbsent(t.id, () => []).add(
              MealTemplateItemEntity(
                id: item.id,
                templateId: item.templateId,
                foodId: item.foodId,
                foodNameSnapshot: item.foodNameSnapshot,
                quantity: item.quantity,
                unitType: item.unitType,
                grams: item.grams,
                kcal: item.kcal,
                protein: item.protein,
                carbs: item.carbs,
                fat: item.fat,
              ),
            );
      }
    }

    return map.values
        .map(
          (t) => MealTemplateEntity(
            id: t.id,
            name: t.name,
            useCount: t.useCount,
            lastUsedAt: t.lastUsedAt,
            createdAt: t.createdAt,
            items: itemsMap[t.id] ?? const [],
          ),
        )
        .toList();
  }

  /// Saves an existing logged meal (and all its items) as a reusable template.
  Future<int> saveMealAsTemplate({
    required String name,
    required List<MealItemEntity> items,
  }) async {
    return db.transaction(() async {
      final templateId = await db.into(db.mealTemplates).insert(
            MealTemplatesCompanion.insert(name: name.trim()),
          );

      for (final item in items) {
        await db.into(db.mealTemplateItems).insert(
              MealTemplateItemsCompanion.insert(
                templateId: templateId,
                foodId: Value(item.foodId),
                foodNameSnapshot: item.foodNameSnapshot,
                quantity: item.quantity,
                unitType: item.unitType,
                grams: Value(item.grams),
                kcal: item.kcal,
                protein: item.protein,
                carbs: item.carbs,
                fat: item.fat,
              ),
            );
      }

      return templateId;
    });
  }

  /// Instantiates a template as a real meal on [dateIso] in a single transaction.
  Future<int> applyTemplateToDate({
    required MealTemplateEntity template,
    required String dateIso,
    String? time,
  }) async {
    return db.transaction(() async {
      final existingMeals = await (db.select(db.meals)
            ..where((m) => m.date.equals(dateIso)))
          .get();
      final sortOrder = existingMeals.isEmpty
          ? 0
          : existingMeals
                  .map((m) => m.sortOrder)
                  .reduce((a, b) => a > b ? a : b) +
              1;

      final mealId = await db.into(db.meals).insert(
            MealsCompanion.insert(
              date: dateIso,
              title: template.name,
              sortOrder: Value(sortOrder),
              time: Value(time),
            ),
          );

      for (final item in template.items) {
        await db.into(db.mealItems).insert(
              MealItemsCompanion.insert(
                mealId: mealId,
                foodId: Value(item.foodId),
                foodNameSnapshot: item.foodNameSnapshot,
                quantity: item.quantity,
                unitType: item.unitType,
                grams: Value(item.grams),
                kcal: item.kcal,
                protein: item.protein,
                carbs: item.carbs,
                fat: item.fat,
              ),
            );
      }

      await (db.update(db.mealTemplates)
            ..where((t) => t.id.equals(template.id)))
          .write(
        MealTemplatesCompanion(
          useCount: Value(template.useCount + 1),
          lastUsedAt: Value(DateTime.now()),
        ),
      );

      return mealId;
    });
  }

  Future<void> deleteTemplate(int templateId) async {
    await (db.delete(db.mealTemplates)..where((t) => t.id.equals(templateId)))
        .go();
  }
}

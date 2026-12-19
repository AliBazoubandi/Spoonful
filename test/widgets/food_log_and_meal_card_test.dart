import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/data/repositories/meal_repository.dart';
import 'package:spoonful/domain/models/food_models.dart';
import 'package:spoonful/domain/models/meal_models.dart';
import 'package:spoonful/presentation/screens/food/food_log_sheet.dart';
import 'package:spoonful/presentation/screens/food/quick_add_dialog.dart';
import 'package:spoonful/presentation/screens/today/widgets/meal_card.dart';
import 'package:spoonful/presentation/state/food_providers.dart';

void main() {
  final sampleRice = FoodWithUnits(
    food: FoodEntity(
      id: 1,
      nameFa: 'برنج کته',
      category: FoodCategory.riceGrains,
      defaultUnitType: FoodUnitType.gram,
      nutritionBasis: NutritionBasis.per100g,
      kcalPer100g: 130,
      proteinPer100g: 2.7,
      carbsPer100g: 28,
      fatPer100g: 0.3,
      emoji: '🍚',
      isCustom: false,
      isFavorite: false,
      isHidden: false,
      verified: true,
      createdAt: DateTime(2026, 1, 1),
    ),
    units: const [
      FoodUnitEntity(
        id: 1,
        foodId: 1,
        unitType: FoodUnitType.gram,
        gramsPerUnit: 1,
      ),
      FoodUnitEntity(
        id: 2,
        foodId: 1,
        unitType: FoodUnitType.tablespoon,
        gramsPerUnit: 18,
      ),
    ],
  );

  group('FoodLogSheet Tests', () {
    testWidgets('Shows gram steppers/presets, disables submit on empty or zero, keeps open on add another', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(() async => db.close());
      await db.into(db.foods).insert(
            FoodsCompanion.insert(
              nameFa: 'برنج کته',
              category: 'riceGrains',
              defaultUnitType: 'gram',
              nutritionBasis: 'per100g',
            ),
          );
      final mealRepo = MealRepository(db);
      final mealId = await mealRepo.createMeal(date: '2026-10-01', title: 'ناهار');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: FoodLogSheet(
                  food: sampleRice,
                  mealId: mealId,
                  mealTitle: 'ناهار',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch explicitly to gram mode (since defaultSpoonKind selects tablespoon when available)
      await tester.tap(find.widgetWithText(ChoiceChip, 'گرم'));
      await tester.pump();

      // Gram-mode steppers and presets
      expect(find.text('+۱۰'), findsOneWidget);
      expect(find.text('-۱۰'), findsOneWidget);
      expect(find.text('۱۵۰'), findsOneWidget);

      final submitFinder = find.widgetWithText(FilledButton, 'ثبت در «ناهار»');
      expect(tester.widget<FilledButton>(submitFinder).onPressed, isNotNull);

      // Type zero -> disabled
      await tester.enterText(find.byType(TextField), '۰');
      await tester.pump();
      expect(tester.widget<FilledButton>(submitFinder).onPressed, isNull);

      // Clear -> disabled
      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      expect(tester.widget<FilledButton>(submitFinder).onPressed, isNull);

      // Enter valid gram value and tap "Add another" -> stays open & logs item
      await tester.enterText(find.byType(TextField), '200');
      await tester.pump();
      final addAnotherFinder =
          find.widgetWithText(OutlinedButton, AppStrings.addAnotherItem);
      await tester.ensureVisible(addAnotherFinder);
      await tester.tap(addAnotherFinder);
      await tester.pumpAndSettle();

      expect(find.byType(FoodLogSheet), findsOneWidget);
      final meals = await mealRepo.getMealsForDate('2026-10-01');
      expect(meals.first.items.length, 1);
      expect(meals.first.items.first.grams, 200.0);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
    });
  });

  group('QuickAddDialog Tests', () {
    testWidgets('Submit button stays disabled for 0 and negative calories', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: QuickAddDialog(mealId: 1, mealTitle: 'عصرانه'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final submitFinder = find.widgetWithText(FilledButton, 'ثبت در وعده');
      final kcalField = find.byType(TextField).at(1);

      await tester.enterText(kcalField, '0');
      await tester.pump();
      expect(tester.widget<FilledButton>(submitFinder).onPressed, isNull);

      await tester.enterText(kcalField, '-150');
      await tester.pump();
      expect(tester.widget<FilledButton>(submitFinder).onPressed, isNull);

      await tester.enterText(kcalField, '150');
      await tester.pump();
      expect(tester.widget<FilledButton>(submitFinder).onPressed, isNotNull);
    });
  });

  group('MealCard Overflow Tests', () {
    testWidgets('Long meal title does not overflow on 320px screen', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final longMeal = MealEntity(
        id: 1,
        date: '2026-10-01',
        title: 'یک وعده بسیار طولانی عصرانه با قهوه و خرما و گردو و شیرینی خانگی',
        time: '17:30',
        createdAt: DateTime(2026, 10, 1),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: MealCard(
                meal: longMeal,
                onAddFood: () {},
                onQuickAdd: () {},
                onRename: () {},
                onDeleteMeal: () {},
                onDeleteItem: (_) {},
                onEditItem: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });
}

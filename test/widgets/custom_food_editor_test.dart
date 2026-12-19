import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/data/repositories/food_repository.dart';
import 'package:spoonful/domain/models/food_models.dart';
import 'package:spoonful/domain/services/nutrition_calculator.dart';
import 'package:spoonful/presentation/screens/food/custom_food_editor_screen.dart';
import 'package:spoonful/presentation/state/food_providers.dart';

void main() {
  testWidgets('CustomFoodEditorScreen saves perUnit food with working kcal calculation', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async => db.close());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          databaseInitProvider.overrideWith((ref) async {}),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: CustomFoodEditorScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Switch to perUnit basis
    await tester.tap(find.text(AppStrings.basisPerUnit));
    await tester.pumpAndSettle();

    // Enter name and nutrition values
    await tester.enterText(
      find.widgetWithText(TextFormField, AppStrings.foodName),
      'کوکو سبزی خانگی',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'کالری کل (کیلوکالری)'),
      '220',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'پروتئین (گرم)'),
      '14',
    );

    // Scroll to save button and tap
    await tester.ensureVisible(find.text(AppStrings.saveFood));
    await tester.tap(find.text(AppStrings.saveFood));
    await tester.pumpAndSettle();

    final repo = FoodRepository(db);
    final saved = await repo.getCustomFoods();
    expect(saved.length, 1);

    final item = saved.first;
    expect(item.food.nutritionBasis, NutritionBasis.perUnit);
    expect(item.defaultUnit?.kcalPerUnit, 220.0);

    final computed = NutritionCalculator.calculateNutrition(
      food: item,
      unitType: item.food.defaultUnitType,
      quantity: 1,
    );
    expect(computed.kcal, 220.0);
    expect(computed.protein, 14.0);
    expect(computed.warning, isNull);
  });
}

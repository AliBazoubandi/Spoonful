import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/data/database/seed_loader.dart';
import 'package:spoonful/data/repositories/food_repository.dart';
import 'package:spoonful/domain/models/food_models.dart';

/// Database instance provider
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

/// Seed initializer provider
final databaseInitProvider = FutureProvider<void>((ref) async {
  final db = ref.watch(databaseProvider);
  await SeedLoader.loadAndSeedIfEmpty(db);
});

/// Repository provider
final foodRepositoryProvider = Provider<FoodRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return FoodRepository(db);
});

/// Search query provider (auto-disposed so reopening search starts clean)
final foodSearchQueryProvider = StateProvider.autoDispose<String>((ref) => '');

/// Category filter provider
final foodCategoryFilterProvider = StateProvider.autoDispose<FoodCategory?>((ref) => null);

/// Favorites only filter provider
final foodFavoritesOnlyProvider = StateProvider.autoDispose<bool>((ref) => false);

/// Hidden foods visibility toggle in search screen
final foodShowHiddenProvider = StateProvider.autoDispose<bool>((ref) => false);

/// Filtered foods list provider
final foodsListProvider = FutureProvider.autoDispose<List<FoodWithUnits>>((ref) async {
  // Ensure DB is seeded before searching
  await ref.watch(databaseInitProvider.future);

  final repository = ref.watch(foodRepositoryProvider);
  final query = ref.watch(foodSearchQueryProvider);
  final category = ref.watch(foodCategoryFilterProvider);
  final onlyFavorites = ref.watch(foodFavoritesOnlyProvider);
  final showHidden = ref.watch(foodShowHiddenProvider);

  return repository.searchFoods(
    query: query,
    category: category,
    onlyFavorites: onlyFavorites,
    includeHidden: showHidden,
    limit: 100,
  );
});

/// Recent / frequently used foods list provider (F-04)
final recentFoodsProvider = FutureProvider.autoDispose<List<FoodWithUnits>>((ref) async {
  await ref.watch(databaseInitProvider.future);
  final repository = ref.watch(foodRepositoryProvider);
  return repository.getRecentAndFrequentFoods(limit: 8);
});

/// Custom foods list provider
final customFoodsListProvider = FutureProvider<List<FoodWithUnits>>((ref) async {
  await ref.watch(databaseInitProvider.future);
  final repository = ref.watch(foodRepositoryProvider);
  return repository.getCustomFoods(includeHidden: true);
});


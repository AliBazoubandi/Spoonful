import 'package:drift/drift.dart';

class Settings extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  RealColumn get dailyKcalGoal => real().nullable()();
  RealColumn get proteinGoalG => real().nullable()();
  RealColumn get carbsGoalG => real().nullable()();
  RealColumn get fatGoalG => real().nullable()();
  TextColumn get userName => text().nullable()();
  IntColumn get userAge => integer().nullable()();
  TextColumn get userSex => text().nullable()(); // male, female, other
  RealColumn get userHeightCm => real().nullable()();
  RealColumn get goalWeightKg => real().nullable()();
  TextColumn get defaultSpoonKind => text().withDefault(const Constant('tablespoon'))();
  TextColumn get themeMode => text().withDefault(const Constant('system'))();

  @override
  Set<Column> get primaryKey => {id};
}

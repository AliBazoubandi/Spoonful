import 'package:drift/drift.dart';

@TableIndex(name: 'food_name_fa_idx', columns: {#nameFa})
@TableIndex(name: 'food_name_fa_norm_idx', columns: {#nameFaNorm})
class Foods extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get nameFa => text()();
  TextColumn get nameFaNorm => text().withDefault(const Constant(''))();
  TextColumn get seedKey => text().nullable()();
  TextColumn get source => text().nullable()();
  TextColumn get category => text()();
  TextColumn get defaultUnitType => text()();
  TextColumn get nutritionBasis => text()();
  RealColumn get kcalPer100g => real().nullable()();
  RealColumn get proteinPer100g => real().nullable()();
  RealColumn get carbsPer100g => real().nullable()();
  RealColumn get fatPer100g => real().nullable()();
  TextColumn get emoji => text().withDefault(const Constant('🥄'))();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  BoolColumn get isHidden => boolean().withDefault(const Constant(false))();
  BoolColumn get verified => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

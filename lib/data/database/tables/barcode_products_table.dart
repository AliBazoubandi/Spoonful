import 'package:drift/drift.dart';
import 'package:spoonful/data/database/tables/foods_table.dart';

/// Local barcode cache mapping EAN/UPC barcodes to food entries.
class BarcodeProducts extends Table {
  TextColumn get barcode => text()();
  IntColumn get foodId =>
      integer().references(Foods, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {barcode};
}

import 'package:drift/drift.dart';

class CartItemsTable extends Table {
  @override
  String get tableName => 'cart_items';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get storeId => text().withDefault(const Constant('default'))();
  TextColumn get productId => text()();
  IntColumn get quantity => integer().withDefault(const Constant(1))();
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();
}

import 'package:drift/drift.dart';
import 'orders_table.dart';

class OrderItemsTable extends Table {
  @override
  String get tableName => 'order_items';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get orderId => text().references(OrdersTable, #id)();
  TextColumn get productId => text()();
  TextColumn get productName => text()();
  RealColumn get productPrice => real()();
  IntColumn get quantity => integer()();
}

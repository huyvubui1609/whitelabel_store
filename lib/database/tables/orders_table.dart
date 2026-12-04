import 'package:drift/drift.dart';

class OrdersTable extends Table {
  @override
  String get tableName => 'orders';

  TextColumn get id => text()();
  TextColumn get storeId => text().withDefault(const Constant('default'))();
  TextColumn get customerName => text()();
  TextColumn get customerPhone => text()();
  TextColumn get customerEmail => text().nullable()();
  TextColumn get deliveryAddress => text()();
  RealColumn get totalAmount => real()();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  TextColumn get paymentMethod => text().withDefault(const Constant('cod'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

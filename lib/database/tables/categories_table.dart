import 'package:drift/drift.dart';

class CategoriesTable extends Table {
  @override
  String get tableName => 'categories';

  TextColumn get id => text()();
  TextColumn get storeId => text().withDefault(const Constant('default'))();
  TextColumn get name => text()();
  TextColumn get iconName => text().withDefault(const Constant('category'))();

  @override
  Set<Column> get primaryKey => {id};
}

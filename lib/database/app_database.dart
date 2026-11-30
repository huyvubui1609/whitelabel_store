import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables/products_table.dart';
import 'tables/categories_table.dart';
import 'tables/cart_items_table.dart';
import 'tables/orders_table.dart';
import 'tables/order_items_table.dart';
import 'daos/product_dao.dart';
import 'daos/cart_dao.dart';
import 'daos/order_dao.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    ProductsTable,
    CategoriesTable,
    CartItemsTable,
    OrdersTable,
    OrderItemsTable,
  ],
  daos: [ProductDao, CartDao, OrderDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'whitelabel_store.db'));
    return NativeDatabase.createInBackground(file);
  });
}

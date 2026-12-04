import 'package:drift/drift.dart';

import 'connection/connection.dart';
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
  AppDatabase([QueryExecutor? executor]) : super(executor ?? openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(cartItemsTable, cartItemsTable.storeId);
            await m.addColumn(ordersTable, ordersTable.storeId);
          }
        },
      );
}

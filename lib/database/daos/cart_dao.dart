import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/cart_items_table.dart';
import '../tables/products_table.dart';

part 'cart_dao.g.dart';

@DriftAccessor(tables: [CartItemsTable, ProductsTable])
class CartDao extends DatabaseAccessor<AppDatabase> with _$CartDaoMixin {
  CartDao(super.db);

  /// Returns all cart items for [storeId] joined with their product data.
  Future<List<TypedResult>> getCartWithProducts({String? storeId}) {
    final query = select(cartItemsTable).join([
      innerJoin(
        productsTable,
        productsTable.id.equalsExp(cartItemsTable.productId),
      ),
    ]);
    if (storeId != null) {
      query.where(cartItemsTable.storeId.equals(storeId));
    }
    return query.get();
  }

  Future<void> upsertCartItem(
    String productId,
    int quantity, {
    String storeId = 'default',
  }) async {
    final existing = await (select(cartItemsTable)
          ..where((c) =>
              c.storeId.equals(storeId) & c.productId.equals(productId)))
        .getSingleOrNull();
    if (existing != null) {
      await (update(cartItemsTable)..where((c) => c.id.equals(existing.id)))
          .write(CartItemsTableCompanion(
              quantity: Value(existing.quantity + quantity)));
    } else {
      await into(cartItemsTable).insert(CartItemsTableCompanion(
        storeId: Value(storeId),
        productId: Value(productId),
        quantity: Value(quantity),
      ));
    }
  }

  Future<void> updateQuantity(
    String productId,
    int quantity, {
    String storeId = 'default',
  }) async {
    if (quantity <= 0) {
      await removeItem(productId, storeId: storeId);
      return;
    }
    await (update(cartItemsTable)
          ..where((c) =>
              c.storeId.equals(storeId) & c.productId.equals(productId)))
        .write(CartItemsTableCompanion(quantity: Value(quantity)));
  }

  Future<void> removeItem(String productId, {String storeId = 'default'}) =>
      (delete(cartItemsTable)
            ..where((c) =>
                c.storeId.equals(storeId) & c.productId.equals(productId)))
          .go();

  Future<void> clearCart({String? storeId}) {
    final stmt = delete(cartItemsTable);
    if (storeId != null) {
      stmt.where((c) => c.storeId.equals(storeId));
    }
    return stmt.go();
  }
}

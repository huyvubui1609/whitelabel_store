import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/cart_items_table.dart';
import '../tables/products_table.dart';

part 'cart_dao.g.dart';

@DriftAccessor(tables: [CartItemsTable, ProductsTable])
class CartDao extends DatabaseAccessor<AppDatabase> with _$CartDaoMixin {
  CartDao(super.db);

  /// Returns all cart items joined with their product data.
  Future<List<TypedResult>> getCartWithProducts() {
    return (select(cartItemsTable).join([
      innerJoin(
        productsTable,
        productsTable.id.equalsExp(cartItemsTable.productId),
      ),
    ])).get();
  }

  Future<void> upsertCartItem(String productId, int quantity) async {
    final existing = await (select(cartItemsTable)
          ..where((c) => c.productId.equals(productId)))
        .getSingleOrNull();
    if (existing != null) {
      await (update(cartItemsTable)
            ..where((c) => c.productId.equals(productId)))
          .write(CartItemsTableCompanion(
              quantity: Value(existing.quantity + quantity)));
    } else {
      await into(cartItemsTable).insert(CartItemsTableCompanion(
        productId: Value(productId),
        quantity: Value(quantity),
      ));
    }
  }

  Future<void> updateQuantity(String productId, int quantity) async {
    if (quantity <= 0) {
      await removeItem(productId);
      return;
    }
    await (update(cartItemsTable)
          ..where((c) => c.productId.equals(productId)))
        .write(CartItemsTableCompanion(quantity: Value(quantity)));
  }

  Future<void> removeItem(String productId) =>
      (delete(cartItemsTable)..where((c) => c.productId.equals(productId)))
          .go();

  Future<void> clearCart() => delete(cartItemsTable).go();
}

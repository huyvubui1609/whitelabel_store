import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/products_table.dart';
import '../tables/categories_table.dart';

part 'product_dao.g.dart';

@DriftAccessor(tables: [ProductsTable, CategoriesTable])
class ProductDao extends DatabaseAccessor<AppDatabase> with _$ProductDaoMixin {
  ProductDao(super.db);

  Future<List<ProductsTableData>> getProducts({
    String? storeId,
    String? categoryId,
    String? query,
  }) {
    var stmt = select(productsTable);
    stmt = stmt
      ..where((p) {
        Expression<bool> filter = const Constant(true);
        if (storeId != null) filter = filter & p.storeId.equals(storeId);
        if (categoryId != null) filter = filter & p.categoryId.equals(categoryId);
        if (query != null && query.isNotEmpty) {
          filter = filter &
              (p.name.contains(query) | p.description.contains(query));
        }
        return filter;
      });
    return stmt.get();
  }

  Future<List<CategoriesTableData>> getCategories({String? storeId}) {
    final stmt = select(categoriesTable);
    if (storeId != null) {
      stmt.where((c) => c.storeId.equals(storeId));
    }
    return stmt.get();
  }

  Future<void> upsertProduct(ProductsTableCompanion product) =>
      into(productsTable).insertOnConflictUpdate(product);

  Future<void> upsertCategory(CategoriesTableCompanion cat) =>
      into(categoriesTable).insertOnConflictUpdate(cat);

  Future<int> deleteProduct(String id) =>
      (delete(productsTable)..where((p) => p.id.equals(id))).go();

  Future<bool> hasProducts({String? storeId}) async {
    final stmt = selectOnly(productsTable)
      ..addColumns([productsTable.id.count()]);
    if (storeId != null) {
      stmt.where(productsTable.storeId.equals(storeId));
    }
    final count = await stmt.getSingle();
    return (count.read(productsTable.id.count()) ?? 0) > 0;
  }

  Future<bool> hasCategories() async {
    final count = await (selectOnly(categoriesTable)
          ..addColumns([categoriesTable.id.count()]))
        .getSingle();
    return (count.read(categoriesTable.id.count()) ?? 0) > 0;
  }
}

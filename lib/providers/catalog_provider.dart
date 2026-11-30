import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../models/category.dart';
import '../models/product.dart';
import 'store_config_provider.dart';

part 'catalog_provider.g.dart';

@riverpod
List<Category> categories(CategoriesRef ref) {
  final service = ref.watch(storeServiceProvider);
  return service.categories;
}

@riverpod
List<Product> products(ProductsRef ref,
    {String? categoryId, String? query}) {
  final service = ref.watch(storeServiceProvider);
  var list = service.products;
  if (categoryId != null) {
    list = list.where((p) => p.categoryId == categoryId).toList();
  }
  if (query != null && query.isNotEmpty) {
    final q = query.toLowerCase();
    list = list
        .where((p) =>
            p.name.toLowerCase().contains(q) ||
            p.description.toLowerCase().contains(q))
        .toList();
  }
  return list;
}

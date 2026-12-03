import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../config/store_config.dart';
import '../database/app_database.dart';
import '../services/drift_store_service.dart';
import '../services/store_service.dart';
import 'cart_provider.dart';
import 'catalog_provider.dart';
import 'order_provider.dart';

part 'store_config_provider.g.dart';

// Singleton DB instance provider
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

// StoreService provider — uses DriftStoreService backed by AppDatabase
final storeServiceProvider = Provider<StoreService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DriftStoreService(db);
});

@riverpod
class ActiveStoreConfig extends _$ActiveStoreConfig {
  @override
  StoreConfig build() => StoreConfig.sweetStore;

  void switchStore(StoreConfig config) {
    final service = ref.read(storeServiceProvider);
    service.loadSampleDataFor(config.storeType);
    // Invalidate catalog, cart, and orders when store switches
    ref.invalidate(categoriesProvider);
    ref.invalidate(productsProvider);
    ref.invalidate(cartNotifierProvider);
    ref.invalidate(ordersNotifierProvider);
    state = config;
  }
}

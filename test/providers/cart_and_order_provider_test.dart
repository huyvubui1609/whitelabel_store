import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whitelabel_store/config/store_config.dart';
import 'package:whitelabel_store/database/app_database.dart';
import 'package:whitelabel_store/models/order.dart';
import 'package:whitelabel_store/providers/cart_provider.dart';
import 'package:whitelabel_store/providers/catalog_provider.dart';
import 'package:whitelabel_store/providers/order_provider.dart';
import 'package:whitelabel_store/providers/store_config_provider.dart';
import 'package:whitelabel_store/services/drift_store_service.dart';
import 'package:whitelabel_store/services/mock_store_service.dart';

void main() {
  late MockStoreService service;
  late ProviderContainer container;

  setUp(() {
    service = MockStoreService()..loadSampleDataFor(StoreType.bakery);
    container = ProviderContainer(
      overrides: [storeServiceProvider.overrideWithValue(service)],
    );
  });

  tearDown(() {
    container.dispose();
  });

  group('CartNotifier & cartTotalProvider', () {
    test('addItem, updateQuantity, removeItem, and clear update cartTotal', () {
      final product = service.products.first;

      expect(container.read(cartNotifierProvider), isEmpty);
      expect(container.read(cartTotalProvider), 0.0);

      container.read(cartNotifierProvider.notifier).addItem(product, quantity: 2);
      expect(container.read(cartNotifierProvider).length, 1);
      expect(container.read(cartTotalProvider), product.price * 2);

      container
          .read(cartNotifierProvider.notifier)
          .updateQuantity(product.id, 4);
      expect(container.read(cartTotalProvider), product.price * 4);

      container.read(cartNotifierProvider.notifier).removeItem(product.id);
      expect(container.read(cartNotifierProvider), isEmpty);
      expect(container.read(cartTotalProvider), 0.0);

      container.read(cartNotifierProvider.notifier).addItem(product);
      expect(container.read(cartNotifierProvider).length, 1);
      container.read(cartNotifierProvider.notifier).clear();
      expect(container.read(cartNotifierProvider), isEmpty);
    });
  });

  group('OrdersNotifier', () {
    test('createOrder clears cart and updateStatus updates order status', () {
      final product = service.products.first;
      container.read(cartNotifierProvider.notifier).addItem(product, quantity: 2);

      final order = container.read(ordersNotifierProvider.notifier).createOrder(
            customerName: 'Test User',
            customerPhone: '0901234567',
            customerEmail: 'test@example.com',
            deliveryAddress: '123 Test St',
          );

      expect(order.totalAmount, product.price * 2);
      expect(container.read(cartNotifierProvider), isEmpty);
      expect(container.read(ordersNotifierProvider).first.id, order.id);

      container
          .read(ordersNotifierProvider.notifier)
          .updateStatus(order.id, OrderStatus.confirmed);
      expect(
        container
            .read(ordersNotifierProvider)
            .firstWhere((o) => o.id == order.id)
            .status,
        OrderStatus.confirmed,
      );
    });
  });

  group('productsProvider search & category filter', () {
    test('filters by query matching name or description case-insensitively', () {
      final all = container.read(productsProvider());
      expect(all.length, 3);

      final searched = container.read(productsProvider(query: 'croissant'));
      expect(searched.length, 1);
      expect(searched.first.name, contains('Croissant'));
    });
  });

  group('ActiveStoreConfig.switchStore with DriftStoreService', () {
    test('loads new store categories and products when switching preset',
        () async {
      final db = AppDatabase(NativeDatabase.memory());
      final driftService = DriftStoreService(db);
      await driftService.ensureInitialized(StoreType.bakery);

      final driftContainer = ProviderContainer(
        overrides: [storeServiceProvider.overrideWithValue(driftService)],
      );
      addTearDown(() async {
        driftContainer.dispose();
        await db.close();
      });

      expect(
        driftContainer.read(productsProvider()).any((p) => p.id == 'p1'),
        isTrue,
      );

      await driftContainer
          .read(activeStoreConfigProvider.notifier)
          .switchStore(StoreConfig.coffeeShop);

      expect(
        driftContainer.read(activeStoreConfigProvider),
        StoreConfig.coffeeShop,
      );
      expect(
        driftContainer
            .read(categoriesProvider)
            .any((c) => c.name.contains('Cà Phê')),
        isTrue,
      );
      expect(
        driftContainer.read(productsProvider()).any((p) => p.id == 'cf1'),
        isTrue,
      );
    });
  });
}

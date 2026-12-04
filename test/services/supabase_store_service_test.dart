import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whitelabel_store/config/store_config.dart';
import 'package:whitelabel_store/database/app_database.dart';
import 'package:whitelabel_store/models/order.dart';
import 'package:whitelabel_store/models/product.dart';
import 'package:whitelabel_store/services/drift_store_service.dart';
import 'package:whitelabel_store/services/supabase_store_service.dart';

void main() {
  group('SupabaseStoreService (offline Drift fallback)', () {
    late AppDatabase db;
    late DriftStoreService drift;
    late SupabaseStoreService service;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      drift = DriftStoreService(db);
      final client = SupabaseClient('https://invalid.local', 'dummy-key');
      service = SupabaseStoreService(client, drift);
      await service.syncFromCloud(storeType: StoreType.bakery);
    });

    tearDown(() async {
      await db.close();
    });

    test('falls back to DriftStoreService catalog when cloud is unreachable',
        () {
      expect(service.categories.length, 3);
      expect(service.products.length, 3);
    });

    test('supports cart, product CRUD, and order creation offline', () async {
      const custom = Product(
        id: 'p_offline_1',
        name: 'Bánh Test Cloud',
        price: 50000,
        imageUrl: 'https://example.com/a.jpg',
        description: 'Test',
        categoryId: 'c_banh',
      );
      service.addProduct(custom);
      expect(service.products.any((p) => p.id == 'p_offline_1'), isTrue);

      service.addToCart(custom, quantity: 2);
      expect(service.cartTotal, 100000);

      final order = service.createOrder(
        customerName: 'Offline Buyer',
        customerPhone: '0901234567',
        deliveryAddress: '123 Test',
        paymentMethod: 'bank_transfer',
      );
      expect(order.paymentMethod, 'bank_transfer');
      expect(service.cart, isEmpty);
      expect(service.orders.first.id, order.id);

      service.updateOrderStatus(order.id, OrderStatus.confirmed);
      expect(
        service.orders.firstWhere((o) => o.id == order.id).status,
        OrderStatus.confirmed,
      );

      await drift.flush();
    });
  });
}

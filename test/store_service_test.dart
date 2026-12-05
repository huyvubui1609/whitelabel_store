import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whitelabel_store/config/store_config.dart';
import 'package:whitelabel_store/database/app_database.dart';
import 'package:whitelabel_store/models/order.dart';
import 'package:whitelabel_store/models/product.dart';
import 'package:whitelabel_store/services/drift_store_service.dart';
import 'package:whitelabel_store/services/mock_store_service.dart';

void main() {
  group('MockStoreService Unit Tests', () {
    late MockStoreService service;

    setUp(() {
      service = MockStoreService();
      service.loadSampleDataFor(StoreType.bakery);
    });

    test('Loads bakery sample data correctly', () {
      expect(service.categories.isNotEmpty, isTrue);
      expect(service.products.isNotEmpty, isTrue);
      expect(service.categories.any((c) => c.name.contains('Bánh')), isTrue);
    });

    test('Switches store type and reloads catalog', () {
      service.loadSampleDataFor(StoreType.coffee);
      expect(service.categories.any((c) => c.name.contains('Cà Phê')), isTrue);
    });

    test('Cart operations: add, increment quantity, calculate total', () {
      service.clearCart();
      expect(service.cart.isEmpty, isTrue);
      expect(service.cartTotal, 0.0);

      final p1 = service.products.first;
      service.addToCart(p1, quantity: 1);
      expect(service.cart.length, 1);
      expect(service.cartTotal, p1.price);

      service.addToCart(p1, quantity: 2);
      expect(service.cart.length, 1);
      expect(service.cart.first.quantity, 3);
      expect(service.cartTotal, p1.price * 3);
    });

    test('Cart operations: update quantity and remove', () {
      service.clearCart();
      final p1 = service.products.first;
      service.addToCart(p1, quantity: 2);

      service.updateCartQuantity(p1.id, 5);
      expect(service.cart.first.quantity, 5);

      service.updateCartQuantity(p1.id, 0);
      expect(service.cart.isEmpty, isTrue);
    });

    test('Product CRUD operations for Admin', () {
      const newProduct = Product(
        id: 'test_p1',
        name: 'Bánh Mì Que',
        price: 15000,
        imageUrl: 'https://example.com/image.png',
        description: 'Bánh mì que cay Hải Phòng',
        categoryId: 'c_banh',
      );

      service.addProduct(newProduct);
      expect(service.products.any((p) => p.id == 'test_p1'), isTrue);

      const updated = Product(
        id: 'test_p1',
        name: 'Bánh Mì Que Giòn Rụm',
        price: 18000,
        imageUrl: 'https://example.com/image.png',
        description: 'Bánh mì que cay Hải Phòng',
        categoryId: 'c_banh',
      );
      service.updateProduct(updated);
      expect(
          service.products.firstWhere((p) => p.id == 'test_p1').price, 18000);

      service.deleteProduct('test_p1');
      expect(service.products.any((p) => p.id == 'test_p1'), isFalse);
    });

    test('Order creation and status lifecycle', () {
      service.clearCart();
      final p = service.products.first;
      service.addToCart(p, quantity: 2);
      final expectedTotal = p.price * 2;

      final order = service.createOrder(
        customerName: 'Lê Văn C',
        customerPhone: '0912345678',
        customerEmail: 'levanc@example.com',
        deliveryAddress: '789 Nguyễn Huệ, Q.1',
      );

      expect(order.customerName, 'Lê Văn C');
      expect(order.customerEmail, 'levanc@example.com');
      expect(order.totalAmount, expectedTotal);
      expect(order.status, OrderStatus.pending);
      expect(service.cart.isEmpty, isTrue);
      expect(service.orders.first.id, order.id);

      service.updateOrderStatus(order.id, OrderStatus.confirmed);
      expect(service.orders.firstWhere((o) => o.id == order.id).status,
          OrderStatus.confirmed);

      service.updateOrderStatus(order.id, OrderStatus.completed);
      expect(service.orders.firstWhere((o) => o.id == order.id).status,
          OrderStatus.completed);
    });
  });

  group('DriftStoreService Unit Tests (in-memory SQLite)', () {
    late AppDatabase db;
    late DriftStoreService service;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      service = DriftStoreService(db);
      await service.ensureInitialized(StoreType.bakery);
    });

    tearDown(() async {
      await db.close();
    });

    test('Seeds bakery categories and products on empty DB', () {
      expect(service.categories.length, 3);
      expect(service.products.length, 3);
      expect(service.categories.any((c) => c.id == 'c_banh'), isTrue);
    });

    test('Persists cart items across service instances', () async {
      final product = service.products.first;
      service.addToCart(product, quantity: 2);
      expect(service.cartTotal, product.price * 2);

      // Simulate app restart by creating a new DriftStoreService on the same DB
      final reloadedService = DriftStoreService(db);
      await reloadedService.ensureInitialized(StoreType.bakery);

      expect(reloadedService.cart.length, 1);
      expect(reloadedService.cart.first.quantity, 2);
      expect(reloadedService.cartTotal, product.price * 2);
    });

    test('Persists orders and clears cart on createOrder', () async {
      final product = service.products.first;
      service.addToCart(product, quantity: 3);

      final order = service.createOrder(
        customerName: 'Phạm Thị D',
        customerPhone: '0909998887',
        customerEmail: 'd@example.com',
        deliveryAddress: '100 Pasteur, Q.1',
        paymentMethod: 'bank_transfer',
      );

      expect(order.totalAmount, product.price * 3);
      expect(order.paymentMethod, 'bank_transfer');
      expect(service.cart.isEmpty, isTrue);

      await service.flush();

      final reloadedService = DriftStoreService(db);
      await reloadedService.ensureInitialized(StoreType.bakery);

      expect(reloadedService.cart.isEmpty, isTrue);
      expect(reloadedService.orders.length, 1);
      expect(reloadedService.orders.first.id, order.id);
      expect(reloadedService.orders.first.paymentMethod, 'bank_transfer');
      expect(reloadedService.orders.first.items.first.quantity, 3);
    });

    test('Persists product CRUD and order status updates across restarts',
        () async {
      const custom = Product(
        id: 'custom_1',
        name: 'Bánh Bông Lan',
        price: 55000,
        imageUrl: 'https://example.com/a.jpg',
        description: 'Mềm mịn',
        categoryId: 'c_banh',
      );
      service.addProduct(custom);
      service.updateProduct(const Product(
        id: 'custom_1',
        name: 'Bánh Bông Lan Trứng Muối',
        price: 65000,
        imageUrl: 'https://example.com/a.jpg',
        description: 'Mềm mịn',
        categoryId: 'c_banh',
      ));

      service.addToCart(custom, quantity: 1);
      final order = service.createOrder(
        customerName: 'Trần Văn E',
        customerPhone: '0901112223',
        deliveryAddress: '12 Nguyễn Trãi',
      );
      service.updateOrderStatus(order.id, OrderStatus.shipping);
      expect(
        service.orders.firstWhere((o) => o.id == order.id).paymentMethod,
        'cod',
      );
      await service.flush();

      final reloaded = DriftStoreService(db);
      await reloaded.ensureInitialized(StoreType.bakery);

      final persistedProduct =
          reloaded.products.firstWhere((p) => p.id == 'custom_1');
      expect(persistedProduct.name, 'Bánh Bông Lan Trứng Muối');
      expect(persistedProduct.price, 65000);
      expect(
        reloaded.orders.firstWhere((o) => o.id == order.id).status,
        OrderStatus.shipping,
      );
      expect(
        reloaded.orders.firstWhere((o) => o.id == order.id).paymentMethod,
        'cod',
      );

      reloaded.deleteProduct('custom_1');
      await reloaded.flush();
      final afterDelete = DriftStoreService(db);
      await afterDelete.ensureInitialized(StoreType.bakery);
      expect(afterDelete.products.any((p) => p.id == 'custom_1'), isFalse);
    });

    test('Isolates cart and orders by storeId when switching stores',
        () async {
      service.addToCart(service.products.first, quantity: 1);
      service.createOrder(
        customerName: 'Bakery Buyer',
        customerPhone: '0901234567',
        deliveryAddress: '1 Lê Lợi',
      );
      service.addToCart(service.products.last, quantity: 2);
      await service.flush();

      await service.ensureInitialized(StoreType.coffee);
      expect(service.cart, isEmpty);
      expect(service.orders, isEmpty);

      await service.ensureInitialized(StoreType.bakery);
      expect(service.cart.length, 1);
      expect(service.orders.length, 1);
      expect(service.orders.first.customerName, 'Bakery Buyer');
    });

    test('Atomically deducts stock quantity upon order creation', () async {
      final initialProduct = service.products.first;
      final initialStock = initialProduct.stockQuantity;

      service.addToCart(initialProduct, quantity: 3);
      service.createOrder(
        customerName: 'Stock Tester',
        customerPhone: '0988776655',
        deliveryAddress: '123 Test Street',
      );
      await service.flush();

      final updatedProduct =
          service.products.firstWhere((p) => p.id == initialProduct.id);
      expect(updatedProduct.stockQuantity, initialStock - 3);
    });
  });

  group('Product Stock Threshold Tests', () {
    test('isOutOfStock evaluates true when stock is 0 or negative', () {
      const p1 = Product(
        id: 'p1',
        name: 'Item 1',
        price: 100,
        imageUrl: '',
        description: '',
        categoryId: 'c1',
        stockQuantity: 0,
      );
      const p2 = Product(
        id: 'p2',
        name: 'Item 2',
        price: 100,
        imageUrl: '',
        description: '',
        categoryId: 'c1',
        stockQuantity: -2,
      );
      const p3 = Product(
        id: 'p3',
        name: 'Item 3',
        price: 100,
        imageUrl: '',
        description: '',
        categoryId: 'c1',
        stockQuantity: 1,
      );

      expect(p1.isOutOfStock, isTrue);
      expect(p2.isOutOfStock, isTrue);
      expect(p3.isOutOfStock, isFalse);
    });

    test('isLowStock evaluates true when 0 < stockQuantity <= 5', () {
      const p0 = Product(
        id: 'p0',
        name: 'Item 0',
        price: 100,
        imageUrl: '',
        description: '',
        categoryId: 'c1',
        stockQuantity: 0,
      );
      const p1 = Product(
        id: 'p1',
        name: 'Item 1',
        price: 100,
        imageUrl: '',
        description: '',
        categoryId: 'c1',
        stockQuantity: 1,
      );
      const p5 = Product(
        id: 'p5',
        name: 'Item 5',
        price: 100,
        imageUrl: '',
        description: '',
        categoryId: 'c1',
        stockQuantity: 5,
      );
      const p6 = Product(
        id: 'p6',
        name: 'Item 6',
        price: 100,
        imageUrl: '',
        description: '',
        categoryId: 'c1',
        stockQuantity: 6,
      );

      expect(p0.isLowStock, isFalse); // out of stock, not just low
      expect(p1.isLowStock, isTrue);
      expect(p5.isLowStock, isTrue);
      expect(p6.isLowStock, isFalse);
    });
  });
}

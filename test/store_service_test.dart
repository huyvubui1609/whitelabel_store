import 'package:flutter_test/flutter_test.dart';
import 'package:whitelabel_store/config/store_config.dart';
import 'package:whitelabel_store/models/order.dart';
import 'package:whitelabel_store/models/product.dart';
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

      // Add same product again -> quantity increments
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

      // Setting quantity to 0 removes the item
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
      expect(service.products.firstWhere((p) => p.id == 'test_p1').price, 18000);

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
      expect(service.cart.isEmpty, isTrue); // Cart must be cleared after order
      expect(service.orders.first.id, order.id);

      // Update status lifecycle
      service.updateOrderStatus(order.id, OrderStatus.confirmed);
      expect(service.orders.firstWhere((o) => o.id == order.id).status, OrderStatus.confirmed);

      service.updateOrderStatus(order.id, OrderStatus.completed);
      expect(service.orders.firstWhere((o) => o.id == order.id).status, OrderStatus.completed);
    });
  });
}

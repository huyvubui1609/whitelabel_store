import 'product.dart';

class CartItem {
  final Product product;
  int quantity;

  CartItem({
    required this.product,
    this.quantity = 1,
  });

  double get totalPrice => product.price * quantity;
}

enum OrderStatus {
  pending,
  confirmed,
  shipping,
  completed,
  cancelled,
}

class Order {
  final String id;
  final String customerName;
  final String customerPhone;
  final String? customerEmail;
  final String deliveryAddress;
  final List<CartItem> items;
  final double totalAmount;
  final OrderStatus status;
  final String paymentMethod;
  final DateTime createdAt;

  const Order({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    this.customerEmail,
    required this.deliveryAddress,
    required this.items,
    required this.totalAmount,
    this.status = OrderStatus.pending,
    this.paymentMethod = 'cod',
    required this.createdAt,
  });
}

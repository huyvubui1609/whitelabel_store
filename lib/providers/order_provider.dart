import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../models/order.dart';
import 'cart_provider.dart';
import 'store_config_provider.dart';

part 'order_provider.g.dart';

@riverpod
class OrdersNotifier extends _$OrdersNotifier {
  @override
  List<Order> build() {
    final service = ref.watch(storeServiceProvider);
    return [...service.orders];
  }

  Order createOrder({
    required String customerName,
    required String customerPhone,
    String? customerEmail,
    required String deliveryAddress,
    String paymentMethod = 'cod',
  }) {
    final service = ref.read(storeServiceProvider);
    final order = service.createOrder(
      customerName: customerName,
      customerPhone: customerPhone,
      customerEmail: customerEmail,
      deliveryAddress: deliveryAddress,
      paymentMethod: paymentMethod,
    );
    state = [...service.orders];
    ref.invalidate(cartNotifierProvider);
    return order;
  }

  void updateStatus(String orderId, OrderStatus status) {
    final service = ref.read(storeServiceProvider);
    service.updateOrderStatus(orderId, status);
    state = [...service.orders];
  }
}

import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../models/order.dart';
import '../models/product.dart';
import 'store_config_provider.dart';

part 'cart_provider.g.dart';

@riverpod
class CartNotifier extends _$CartNotifier {
  @override
  List<CartItem> build() {
    final service = ref.watch(storeServiceProvider);
    return [...service.cart];
  }

  void addItem(Product product, {int quantity = 1}) {
    final service = ref.read(storeServiceProvider);
    service.addToCart(product, quantity: quantity);
    state = [...service.cart];
  }

  void removeItem(String productId) {
    final service = ref.read(storeServiceProvider);
    service.removeFromCart(productId);
    state = [...service.cart];
  }

  void updateQuantity(String productId, int quantity) {
    final service = ref.read(storeServiceProvider);
    service.updateCartQuantity(productId, quantity);
    state = [...service.cart];
  }

  void clear() {
    final service = ref.read(storeServiceProvider);
    service.clearCart();
    state = const [];
  }
}

@riverpod
double cartTotal(CartTotalRef ref) {
  final items = ref.watch(cartNotifierProvider);
  return items.fold(0.0, (sum, item) => sum + item.totalPrice);
}

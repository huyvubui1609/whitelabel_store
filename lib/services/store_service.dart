import '../config/store_config.dart';
import '../models/category.dart';
import '../models/order.dart';
import '../models/product.dart';

/// Abstract store repository contract for White-Label operations.
///
/// Enables seamless transition between Mock, SQLite local, and Cloud (Supabase/REST) backends.
abstract class StoreService {
  List<Category> get categories;
  List<Product> get products;
  List<CartItem> get cart;
  List<Order> get orders;

  double get cartTotal;

  void loadSampleDataFor(StoreType storeType);

  // Cart operations
  void addToCart(Product product, {int quantity = 1});
  void removeFromCart(String productId);
  void updateCartQuantity(String productId, int quantity);
  void clearCart();

  // Product CRUD (Merchant/Admin)
  void addProduct(Product product);
  void updateProduct(Product product);
  void deleteProduct(String id);

  // Order Operations (Customer & Merchant)
  Order createOrder({
    required String customerName,
    required String customerPhone,
    String? customerEmail,
    required String deliveryAddress,
    String paymentMethod = 'cod',
  });
  void updateOrderStatus(String orderId, OrderStatus status);
}

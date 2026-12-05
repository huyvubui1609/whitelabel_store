import '../config/store_config.dart';
import '../models/category.dart';
import '../models/order.dart';
import '../models/product.dart';
import 'store_service.dart';

/// In-memory implementation of [StoreService] for prototyping and tests.
// shortcut: in-memory state is lost on app restart, upgrade to SQLite/Isar or REST API backend when persistence or multi-device sync is required.
class MockStoreService implements StoreService {
  static final MockStoreService _instance = MockStoreService._internal();
  factory MockStoreService() => _instance;
  MockStoreService._internal();

  final List<Category> _categories = [];
  final List<Product> _products = [];
  final List<CartItem> _cart = [];
  final List<Order> _orders = [];

  @override
  List<Category> get categories => List.unmodifiable(_categories);
  @override
  List<Product> get products => List.unmodifiable(_products);
  @override
  List<CartItem> get cart => _cart;
  @override
  List<Order> get orders => List.unmodifiable(_orders);

  @override
  void loadSampleDataFor(StoreType storeType) {
    _categories.clear();
    _products.clear();
    _cart.clear();

    switch (storeType) {
      case StoreType.bakery:
        _loadBakeryData();
        break;
      case StoreType.coffee:
        _loadCoffeeData();
        break;
      case StoreType.fashion:
        _loadFashionData();
        break;
      default:
        _loadBakeryData();
    }
    _loadSampleOrders();
  }

  void _loadBakeryData() {
    _categories.addAll([
      const Category(id: 'c_banh', name: 'Bánh Ngọt & Bánh Mì', icon: 'cake'),
      const Category(id: 'c_keo', name: 'Kẹo & Mứt Trái Cây', icon: 'icecream'),
      const Category(id: 'c_qua', name: 'Hộp Quà Bánh Kẹo', icon: 'card_giftcard'),
    ]);

    _products.addAll([
      const Product(
        id: 'p1',
        name: 'Bánh Mousse Dâu Tây',
        price: 45000,
        imageUrl: 'https://images.unsplash.com/photo-1565958011703-44f9829ba187?w=500',
        description: 'Bánh mouse vị dâu tây tự nhiên mát lạnh, mềm mịn và ít ngọt.',
        categoryId: 'c_banh',
      ),
      const Product(
        id: 'p2',
        name: 'Bánh Croissant Bơ Pháp',
        price: 32000,
        imageUrl: 'https://images.unsplash.com/photo-1555507036-ab1f4038808a?w=500',
        description: 'Bánh sừng bò ngàn lớp thơm lừng mùi bơ tươi nhập khẩu.',
        categoryId: 'c_banh',
      ),
      const Product(
        id: 'p3',
        name: 'Kẹo Dẻo Trái Cây Hộp Thiếc',
        price: 65000,
        imageUrl: 'https://images.unsplash.com/photo-1582058091505-f87a2e55a40f?w=500',
        description: 'Kẹo dẻo hương vị cam, chanh, nho cao cấp nhập khẩu.',
        categoryId: 'c_keo',
      ),
    ]);
  }

  void _loadCoffeeData() {
    _categories.addAll([
      const Category(id: 'c_cafe', name: 'Cà Phê Pha Máy & Phin', icon: 'coffee'),
      const Category(id: 'c_tra', name: 'Trà Trái Cây Tươi', icon: 'local_drink'),
      const Category(id: 'c_snack', name: 'Bánh Ăn Kèm', icon: 'bakery_dining'),
    ]);

    _products.addAll([
      const Product(
        id: 'cf1',
        name: 'Cà Phê Muối Đặc Sản',
        price: 35000,
        imageUrl: 'https://images.unsplash.com/photo-1514432324607-a09d9b4aefdd?w=500',
        description: 'Cà phê robusta đậm đà kết hợp lớp kem muối béo ngậy.',
        categoryId: 'c_cafe',
      ),
      const Product(
        id: 'cf2',
        name: 'Trà Đào Cam Sả',
        price: 42000,
        imageUrl: 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=500',
        description: 'Vị trà thanh mát hòa quyện đào giòn và sả thơm dịu.',
        categoryId: 'c_tra',
      ),
    ]);
  }

  void _loadFashionData() {
    _categories.addAll([
      const Category(id: 'c_ao', name: 'Áo Sơ Mi & Áo Thun', icon: 'checkroom'),
      const Category(id: 'c_quan', name: 'Quần Tây & Jeans', icon: 'dry_cleaning'),
      const Category(id: 'c_phukien', name: 'Phụ Kiện Thời Trang', icon: 'watch'),
    ]);

    _products.addAll([
      const Product(
        id: 'f1',
        name: 'Áo Sơ Mi Linen Form Rộng',
        price: 350000,
        imageUrl: 'https://images.unsplash.com/photo-1598033129183-c4f50c736f10?w=500',
        description: 'Chất liệu linen thoáng mát cho ngày hè năng động.',
        categoryId: 'c_ao',
      ),
    ]);
  }

  void _loadSampleOrders() {
    _orders.clear();
    _orders.addAll([
      Order(
        id: 'ORD-1001',
        customerName: 'Nguyễn Văn A',
        customerPhone: '0901234567',
        customerEmail: 'nguyenvana@example.com',
        deliveryAddress: '123 Lê Lợi, Q.1, TP.HCM',
        items: [
          if (_products.isNotEmpty) CartItem(product: _products.first, quantity: 2),
        ],
        totalAmount: _products.isNotEmpty ? _products.first.price * 2 : 70000,
        status: OrderStatus.confirmed,
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      ),
      Order(
        id: 'ORD-1002',
        customerName: 'Trần Thị B',
        customerPhone: '0987654321',
        customerEmail: 'tranthib@example.com',
        deliveryAddress: '456 Hai Bà Trưng, Q.3, TP.HCM',
        items: [
          if (_products.length > 1) CartItem(product: _products[1], quantity: 1),
        ],
        totalAmount: _products.length > 1 ? _products[1].price : 45000,
        status: OrderStatus.pending,
        createdAt: DateTime.now().subtract(const Duration(minutes: 30)),
      ),
    ]);
  }

  // Cart operations
  @override
  void addToCart(Product product, {int quantity = 1}) {
    final index = _cart.indexWhere((item) => item.product.id == product.id);
    if (index >= 0) {
      _cart[index].quantity += quantity;
    } else {
      _cart.add(CartItem(product: product, quantity: quantity));
    }
  }

  @override
  void removeFromCart(String productId) {
    _cart.removeWhere((item) => item.product.id == productId);
  }

  @override
  void updateCartQuantity(String productId, int quantity) {
    if (quantity <= 0) {
      removeFromCart(productId);
      return;
    }
    final index = _cart.indexWhere((item) => item.product.id == productId);
    if (index >= 0) {
      _cart[index].quantity = quantity;
    }
  }

  @override
  void clearCart() => _cart.clear();

  @override
  double get cartTotal => _cart.fold(0, (sum, item) => sum + item.totalPrice);

  // Product CRUD for Admin
  @override
  void addProduct(Product product) => _products.add(product);

  @override
  void updateProduct(Product product) {
    final index = _products.indexWhere((p) => p.id == product.id);
    if (index >= 0) {
      _products[index] = product;
    }
  }

  @override
  void deleteProduct(String id) => _products.removeWhere((p) => p.id == id);

  // Order Management
  @override
  Order createOrder({
    required String customerName,
    required String customerPhone,
    String? customerEmail,
    required String deliveryAddress,
    String paymentMethod = 'cod',
  }) {
    final order = Order(
      id: 'ORD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      customerName: customerName,
      customerPhone: customerPhone,
      customerEmail: customerEmail,
      deliveryAddress: deliveryAddress,
      items: List.from(_cart),
      totalAmount: cartTotal,
      status: OrderStatus.pending,
      paymentMethod: paymentMethod,
      createdAt: DateTime.now(),
    );
    // Deduct stock for each cart item
    for (final item in _cart) {
      final pIdx = _products.indexWhere((p) => p.id == item.product.id);
      if (pIdx >= 0) {
        final cur = _products[pIdx];
        final newStock = (cur.stockQuantity - item.quantity).clamp(0, 999999);
        _products[pIdx] = cur.copyWith(
          stockQuantity: newStock,
          isAvailable: newStock > 0,
        );
      }
    }
    _orders.insert(0, order);
    clearCart();
    return order;
  }

  @override
  void updateOrderStatus(String orderId, OrderStatus status) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index >= 0) {
      final old = _orders[index];
      _orders[index] = Order(
        id: old.id,
        customerName: old.customerName,
        customerPhone: old.customerPhone,
        customerEmail: old.customerEmail,
        deliveryAddress: old.deliveryAddress,
        items: old.items,
        totalAmount: old.totalAmount,
        status: status,
        paymentMethod: old.paymentMethod,
        createdAt: old.createdAt,
      );
    }
  }
}

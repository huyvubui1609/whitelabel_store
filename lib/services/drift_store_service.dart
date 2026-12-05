import 'package:drift/drift.dart';
import '../config/store_config.dart';
import '../database/app_database.dart';
import '../models/category.dart';
import '../models/order.dart';
import '../models/product.dart';
import 'store_service.dart';

// shortcut: in-device only, no cross-device sync; upgrade when Supabase backend is added in MVP 3.
class DriftStoreService implements StoreService {
  final AppDatabase _db;
  StoreType _activeStoreType = StoreType.bakery;

  DriftStoreService(this._db);

  // --- Synchronous state (cached from DB, populated via loadSampleDataFor) ---
  List<Category> _categories = [];
  List<Product> _products = [];
  final List<CartItem> _cartCache = [];
  List<Order> _orders = [];

  @override
  List<Category> get categories => List.unmodifiable(_categories);

  @override
  List<Product> get products => List.unmodifiable(_products);

  @override
  List<CartItem> get cart => List.unmodifiable(_cartCache);

  @override
  List<Order> get orders => List.unmodifiable(_orders);

  @override
  double get cartTotal =>
      _cartCache.fold(0, (sum, item) => sum + item.totalPrice);

  // Serializes fire-and-forget DB writes so sequential sync calls (e.g. addToCart -> createOrder) never race.
  Future<void> _writeQueue = Future.value();

  void _enqueue(Future<void> Function() op) {
    _writeQueue = _writeQueue.then((_) => op(), onError: (_) => op());
  }

  /// Waits for all queued DB writes to finish.
  Future<void> flush() => _writeQueue;

  /// Seeds sample data on first launch, then loads from DB.
  @override
  void loadSampleDataFor(StoreType storeType) {
    ensureInitialized(storeType);
  }

  /// Awaits DB seeding (if empty for [storeType]) and loads catalog, cart, and orders.
  Future<void> ensureInitialized(StoreType storeType) async {
    _activeStoreType = storeType;
    await _writeQueue;
    final hasProducts =
        await _db.productDao.hasProducts(storeId: storeType.name);
    if (!hasProducts) {
      await _insertSampleData(storeType);
    }
    await _loadFromDb();
  }

  Future<void> _loadFromDb() async {
    final storeId = _activeStoreType.name;
    final rows = await _db.productDao.getProducts(storeId: storeId);
    _products = rows.map(_rowToProduct).toList();

    final catRows = await _db.productDao.getCategories(storeId: storeId);
    _categories = catRows.map(_rowToCategory).toList();

    final orderRows = await _db.orderDao.getAllOrders(storeId: storeId);
    final orderIds = orderRows.map((o) => o.id).toList();
    final allOrderItems = await _db.orderDao.getOrderItemsForOrders(orderIds);
    final itemsByOrder = <String, List<OrderItemsTableData>>{};
    for (final item in allOrderItems) {
      itemsByOrder.putIfAbsent(item.orderId, () => []).add(item);
    }
    _orders = orderRows
        .map((o) => _rowToOrder(o, itemsByOrder[o.id] ?? const []))
        .toList();

    final cartRows = await _db.cartDao.getCartWithProducts(storeId: storeId);
    _cartCache.clear();
    for (final row in cartRows) {
      final productRow = row.readTable(_db.productsTable);
      final cartRow = row.readTable(_db.cartItemsTable);
      final product = _rowToProduct(productRow);
      final existing = _cartCache.indexWhere((c) => c.product.id == product.id);
      if (existing >= 0) {
        _cartCache[existing].quantity += cartRow.quantity;
      } else {
        _cartCache.add(CartItem(product: product, quantity: cartRow.quantity));
      }
    }
  }

  // --- Cart operations ---

  @override
  void addToCart(Product product, {int quantity = 1}) {
    final storeId = _activeStoreType.name;
    _enqueue(() =>
        _db.cartDao.upsertCartItem(product.id, quantity, storeId: storeId));
    final idx = _cartCache.indexWhere((c) => c.product.id == product.id);
    if (idx >= 0) {
      _cartCache[idx].quantity += quantity;
    } else {
      _cartCache.add(CartItem(product: product, quantity: quantity));
    }
  }

  @override
  void removeFromCart(String productId) {
    final storeId = _activeStoreType.name;
    _enqueue(() => _db.cartDao.removeItem(productId, storeId: storeId));
    _cartCache.removeWhere((c) => c.product.id == productId);
  }

  @override
  void updateCartQuantity(String productId, int quantity) {
    final storeId = _activeStoreType.name;
    _enqueue(() =>
        _db.cartDao.updateQuantity(productId, quantity, storeId: storeId));
    if (quantity <= 0) {
      _cartCache.removeWhere((c) => c.product.id == productId);
    } else {
      final idx = _cartCache.indexWhere((c) => c.product.id == productId);
      if (idx >= 0) _cartCache[idx].quantity = quantity;
    }
  }

  @override
  void clearCart() {
    final storeId = _activeStoreType.name;
    _enqueue(() => _db.cartDao.clearCart(storeId: storeId));
    _cartCache.clear();
  }

  // --- Product CRUD ---

  @override
  void addProduct(Product product) {
    _enqueue(() => _db.productDao.upsertProduct(_productToCompanion(product)));
    _products = [..._products, product];
  }

  @override
  void updateProduct(Product product) {
    _enqueue(() => _db.productDao.upsertProduct(_productToCompanion(product)));
    final idx = _products.indexWhere((p) => p.id == product.id);
    if (idx >= 0) {
      final updated = [..._products];
      updated[idx] = product;
      _products = updated;
    }
  }

  @override
  void deleteProduct(String id) {
    _enqueue(() => _db.productDao.deleteProduct(id));
    _products = _products.where((p) => p.id != id).toList();
  }

  // --- Order operations ---

  @override
  Order createOrder({
    required String customerName,
    required String customerPhone,
    String? customerEmail,
    required String deliveryAddress,
    String paymentMethod = 'cod',
  }) {
    final storeId = _activeStoreType.name;
    final orderId = 'ORD-${DateTime.now().microsecondsSinceEpoch}';
    final total = cartTotal;
    final now = DateTime.now();
    final itemsSnapshot = List<CartItem>.from(_cartCache);

    final order = Order(
      id: orderId,
      customerName: customerName,
      customerPhone: customerPhone,
      customerEmail: customerEmail,
      deliveryAddress: deliveryAddress,
      items: itemsSnapshot,
      totalAmount: total,
      status: OrderStatus.pending,
      paymentMethod: paymentMethod,
      createdAt: now,
    );

    _enqueue(() => _db.transaction(() async {
          await _db.orderDao.insertOrder(OrdersTableCompanion(
            id: Value(orderId),
            storeId: Value(storeId),
            customerName: Value(customerName),
            customerPhone: Value(customerPhone),
            customerEmail: Value(customerEmail),
            deliveryAddress: Value(deliveryAddress),
            totalAmount: Value(total),
            status: const Value('pending'),
            paymentMethod: Value(paymentMethod),
            createdAt: Value(now),
          ));
          for (final item in itemsSnapshot) {
            await _db.orderDao.insertOrderItem(OrderItemsTableCompanion(
              orderId: Value(orderId),
              productId: Value(item.product.id),
              productName: Value(item.product.name),
              productPrice: Value(item.product.price),
              quantity: Value(item.quantity),
            ));
          }
          await _db.cartDao.clearCart(storeId: storeId);
        }));

    _orders = [order, ..._orders];
    for (final item in itemsSnapshot) {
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
    _cartCache.clear();
    return order;
  }

  @override
  void updateOrderStatus(String orderId, OrderStatus status) {
    _enqueue(() => _db.orderDao.updateOrderStatus(orderId, status.name));
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx >= 0) {
      final old = _orders[idx];
      final updated = [..._orders];
      updated[idx] = Order(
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
      _orders = updated;
    }
  }

  // --- Mappers ---

  Product _rowToProduct(ProductsTableData row) => Product(
        id: row.id,
        name: row.name,
        price: row.price,
        imageUrl: row.imageUrl,
        description: row.description,
        categoryId: row.categoryId,
        isAvailable: row.isAvailable,
      );

  Category _rowToCategory(CategoriesTableData row) => Category(
        id: row.id,
        name: row.name,
        icon: row.iconName,
      );

  Order _rowToOrder(
      OrdersTableData row, List<OrderItemsTableData> itemRows) {
    // Reconstruct CartItem list from stored order items
    final items = itemRows.map((i) {
      final product = Product(
        id: i.productId,
        name: i.productName,
        price: i.productPrice,
        imageUrl: '',
        description: '',
        categoryId: '',
      );
      return CartItem(product: product, quantity: i.quantity);
    }).toList();

    return Order(
      id: row.id,
      customerName: row.customerName,
      customerPhone: row.customerPhone,
      customerEmail: row.customerEmail,
      deliveryAddress: row.deliveryAddress,
      items: items,
      totalAmount: row.totalAmount,
      status: _parseStatus(row.status),
      paymentMethod: row.paymentMethod,
      createdAt: row.createdAt,
    );
  }

  OrderStatus _parseStatus(String s) =>
      OrderStatus.values.firstWhere((e) => e.name == s,
          orElse: () => OrderStatus.pending);

  ProductsTableCompanion _productToCompanion(Product p) =>
      ProductsTableCompanion(
        id: Value(p.id),
        storeId: Value(_activeStoreType.name),
        name: Value(p.name),
        price: Value(p.price),
        imageUrl: Value(p.imageUrl),
        description: Value(p.description),
        categoryId: Value(p.categoryId),
        isAvailable: Value(p.isAvailable),
      );

  // --- Sample data seeder ---

  Future<void> _insertSampleData(StoreType storeType) async {
    switch (storeType) {
      case StoreType.bakery:
        await _seedBakery();
      case StoreType.coffee:
        await _seedCoffee();
      case StoreType.fashion:
        await _seedFashion();
      default:
        await _seedBakery();
    }
  }

  Future<void> _seedBakery() async {
    final storeId = Value(StoreType.bakery.name);
    for (final cat in [
      ('c_banh', 'Bánh Ngọt & Bánh Mì', 'cake'),
      ('c_keo', 'Kẹo & Mứt Trái Cây', 'icecream'),
      ('c_qua', 'Hộp Quà Bánh Kẹo', 'card_giftcard'),
    ]) {
      await _db.productDao.upsertCategory(CategoriesTableCompanion(
        id: Value(cat.$1),
        storeId: storeId,
        name: Value(cat.$2),
        iconName: Value(cat.$3),
      ));
    }
    for (final p in [
      (
        'p1',
        'Bánh Mousse Dâu Tây',
        45000.0,
        'https://images.unsplash.com/photo-1565958011703-44f9829ba187?w=500',
        'Bánh mouse vị dâu tây tự nhiên mát lạnh, mềm mịn và ít ngọt.',
        'c_banh'
      ),
      (
        'p2',
        'Bánh Croissant Bơ Pháp',
        32000.0,
        'https://images.unsplash.com/photo-1555507036-ab1f4038808a?w=500',
        'Bánh sừng bò ngàn lớp thơm lừng mùi bơ tươi nhập khẩu.',
        'c_banh'
      ),
      (
        'p3',
        'Kẹo Dẻo Trái Cây Hộp Thiếc',
        65000.0,
        'https://images.unsplash.com/photo-1582058091505-f87a2e55a40f?w=500',
        'Kẹo dẻo hương vị cam, chanh, nho cao cấp nhập khẩu.',
        'c_keo'
      ),
    ]) {
      await _db.productDao.upsertProduct(ProductsTableCompanion(
        id: Value(p.$1),
        storeId: storeId,
        name: Value(p.$2),
        price: Value(p.$3),
        imageUrl: Value(p.$4),
        description: Value(p.$5),
        categoryId: Value(p.$6),
      ));
    }
  }

  Future<void> _seedCoffee() async {
    final storeId = Value(StoreType.coffee.name);
    for (final cat in [
      ('c_cafe', 'Cà Phê Pha Máy & Phin', 'coffee'),
      ('c_tra', 'Trà Trái Cây Tươi', 'local_drink'),
      ('c_snack', 'Bánh Ăn Kèm', 'bakery_dining'),
    ]) {
      await _db.productDao.upsertCategory(CategoriesTableCompanion(
        id: Value(cat.$1),
        storeId: storeId,
        name: Value(cat.$2),
        iconName: Value(cat.$3),
      ));
    }
    for (final p in [
      (
        'cf1',
        'Cà Phê Muối Đặc Sản',
        35000.0,
        'https://images.unsplash.com/photo-1514432324607-a09d9b4aefdd?w=500',
        'Cà phê robusta đậm đà kết hợp lớp kem muối béo ngậy.',
        'c_cafe'
      ),
      (
        'cf2',
        'Trà Đào Cam Sả',
        42000.0,
        'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=500',
        'Vị trà thanh mát hòa quyện đào giòn và sả thơm dịu.',
        'c_tra'
      ),
    ]) {
      await _db.productDao.upsertProduct(ProductsTableCompanion(
        id: Value(p.$1),
        storeId: storeId,
        name: Value(p.$2),
        price: Value(p.$3),
        imageUrl: Value(p.$4),
        description: Value(p.$5),
        categoryId: Value(p.$6),
      ));
    }
  }

  Future<void> _seedFashion() async {
    final storeId = Value(StoreType.fashion.name);
    for (final cat in [
      ('c_ao', 'Áo Sơ Mi & Áo Thun', 'checkroom'),
      ('c_quan', 'Quần Tây & Jeans', 'dry_cleaning'),
      ('c_phukien', 'Phụ Kiện Thời Trang', 'watch'),
    ]) {
      await _db.productDao.upsertCategory(CategoriesTableCompanion(
        id: Value(cat.$1),
        storeId: storeId,
        name: Value(cat.$2),
        iconName: Value(cat.$3),
      ));
    }
    await _db.productDao.upsertProduct(ProductsTableCompanion(
      id: const Value('f1'),
      storeId: storeId,
      name: const Value('Áo Sơ Mi Linen Form Rộng'),
      price: const Value(350000.0),
      imageUrl: const Value(
          'https://images.unsplash.com/photo-1598033129183-c4f50c736f10?w=500'),
      description:
          const Value('Chất liệu linen thoáng mát cho ngày hè năng động.'),
      categoryId: const Value('c_ao'),
    ));
  }
}

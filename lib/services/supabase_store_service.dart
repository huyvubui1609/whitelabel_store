import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/store_config.dart';
import '../models/category.dart';
import '../models/order.dart';
import '../models/product.dart';
import 'drift_store_service.dart';
import 'store_service.dart';

// shortcut: fire-and-forget cloud sync with DriftStoreService offline fallback; upgrade to persistent outbox queue when multi-device conflict resolution is needed.
class SupabaseStoreService implements StoreService {
  final SupabaseClient _client;
  final DriftStoreService _localFallback;
  String? activeStoreId;
  StoreConfig? fetchedStoreConfig;

  List<Category> _categories = [];
  List<Product> _products = [];
  List<Order> _orders = [];
  bool _cloudSynced = false;

  SupabaseStoreService(
    this._client,
    this._localFallback, {
    this.activeStoreId,
  });

  @override
  List<Category> get categories =>
      _cloudSynced ? List.unmodifiable(_categories) : _localFallback.categories;

  @override
  List<Product> get products =>
      _cloudSynced ? List.unmodifiable(_products) : _localFallback.products;

  @override
  List<CartItem> get cart => _localFallback.cart;

  @override
  List<Order> get orders =>
      _cloudSynced ? List.unmodifiable(_orders) : _localFallback.orders;

  @override
  double get cartTotal => _localFallback.cartTotal;

  static final _uuidRegex = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  @override
  void loadSampleDataFor(StoreType storeType) {
    _cloudSynced = false;
    _localFallback.loadSampleDataFor(storeType);
  }

  /// Syncs catalog and orders from Supabase; falls back to DriftStoreService if offline.
  Future<void> syncFromCloud({StoreType storeType = StoreType.bakery}) async {
    await _localFallback.ensureInitialized(storeType);
    try {
      final storeId = activeStoreId;
      if (storeId == null) {
        final stores = await _client
            .from('stores')
            .select()
            .limit(1)
            .timeout(const Duration(seconds: 2));
        if (stores.isNotEmpty) {
          final storeData = stores.first;
          activeStoreId = storeData['id'] as String?;
          fetchedStoreConfig = StoreConfig.fromMap(storeData);
        }
      }
      if (activeStoreId == null) return;

      final sid = activeStoreId!;
      final catRows = await _client
          .from('categories')
          .select()
          .eq('store_id', sid)
          .timeout(const Duration(seconds: 2));
      _categories = catRows
          .map((r) => Category(
                id: r['id'] as String,
                name: r['name'] as String,
                icon: (r['icon_name'] as String?) ?? 'category',
              ))
          .toList();

      final prodRows = await _client
          .from('products')
          .select()
          .eq('store_id', sid)
          .timeout(const Duration(seconds: 2));
      _products = prodRows
          .map((r) => Product(
                id: r['id'] as String,
                name: r['name'] as String,
                price: (r['price'] as num).toDouble(),
                imageUrl: (r['image_url'] as String?) ?? '',
                description: (r['description'] as String?) ?? '',
                categoryId: (r['category_id'] as String?) ?? '',
                isAvailable: (r['is_available'] as bool?) ?? true,
                stockQuantity: (r['stock_quantity'] as num?)?.toInt() ?? 100,
              ))
          .toList();

      final orderRows = await _client
          .from('orders')
          .select('*, order_items(*)')
          .eq('store_id', sid)
          .order('created_at', ascending: false)
          .timeout(const Duration(seconds: 2));
      _orders = orderRows.map(_mapOrderRow).toList();
      _cloudSynced = true;
    } catch (_) {
      // Offline or unconfigured table: keep _localFallback data
      _cloudSynced = false;
    }
  }

  // --- Cart operations (always local to device) ---

  @override
  void addToCart(Product product, {int quantity = 1}) =>
      _localFallback.addToCart(product, quantity: quantity);

  @override
  void removeFromCart(String productId) =>
      _localFallback.removeFromCart(productId);

  @override
  void updateCartQuantity(String productId, int quantity) =>
      _localFallback.updateCartQuantity(productId, quantity);

  @override
  void clearCart() => _localFallback.clearCart();

  // --- Product CRUD ---

  @override
  void addProduct(Product product) {
    _localFallback.addProduct(product);
    if (_cloudSynced) {
      _products = [..._products, product];
    }
    final sid = activeStoreId;
    if (sid != null) {
      _client.from('products').insert({
        if (_uuidRegex.hasMatch(product.id)) 'id': product.id,
        'store_id': sid,
        'category_id':
            _uuidRegex.hasMatch(product.categoryId) ? product.categoryId : null,
        'name': product.name,
        'description': product.description,
        'price': product.price,
        'image_url': product.imageUrl,
        'is_available': product.isAvailable,
        'stock_quantity': product.stockQuantity,
      }).catchError((_) {});
    }
  }

  @override
  void updateProduct(Product product) {
    _localFallback.updateProduct(product);
    if (_cloudSynced) {
      final idx = _products.indexWhere((p) => p.id == product.id);
      if (idx >= 0) {
        final next = [..._products];
        next[idx] = product;
        _products = next;
      }
    }
    if (_uuidRegex.hasMatch(product.id)) {
      _client
          .from('products')
          .update({
            'name': product.name,
            'description': product.description,
            'price': product.price,
            'image_url': product.imageUrl,
            if (_uuidRegex.hasMatch(product.categoryId))
              'category_id': product.categoryId,
            'is_available': product.isAvailable,
            'stock_quantity': product.stockQuantity,
          })
          .eq('id', product.id)
          .catchError((_) {});
    }
  }

  @override
  void deleteProduct(String id) {
    _localFallback.deleteProduct(id);
    if (_cloudSynced) {
      _products = _products.where((p) => p.id != id).toList();
    }
    if (_uuidRegex.hasMatch(id)) {
      _client.from('products').delete().eq('id', id).catchError((_) {});
    }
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
    final order = _localFallback.createOrder(
      customerName: customerName,
      customerPhone: customerPhone,
      customerEmail: customerEmail,
      deliveryAddress: deliveryAddress,
      paymentMethod: paymentMethod,
    );
    if (_cloudSynced) {
      _orders = [order, ..._orders];
      for (final item in order.items) {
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
    }

    final sid = activeStoreId;
    if (sid != null) {
      _syncOrderToCloud(sid, order);
    }
    return order;
  }

  Future<void> _syncOrderToCloud(String storeId, Order order) async {
    const maxRetries = 3;
    final idempotencyKey = order.id;

    for (var attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        // 1. Attempt atomic RPC checkout with idempotency key
        final res = await _client.rpc('create_order_with_items', params: {
          'p_store_id': storeId,
          'p_customer_name': order.customerName,
          'p_customer_phone': order.customerPhone,
          'p_customer_email': order.customerEmail,
          'p_delivery_address': order.deliveryAddress,
          'p_total_amount': order.totalAmount,
          'p_payment_method': order.paymentMethod,
          'p_idempotency_key': idempotencyKey,
          'p_items': order.items
              .map((i) => {
                    'product_id': i.product.id,
                    'product_name': i.product.name,
                    'product_price': i.product.price,
                    'quantity': i.quantity,
                  })
              .toList(),
        });

        // Update local order code if cloud assigned one
        if (res is Map && res['order_code'] != null) {
          final cloudCode = res['order_code'] as String;
          final idx = _orders.indexWhere((o) => o.id == order.id);
          if (idx >= 0) {
            _orders[idx] = _orders[idx].copyWith(orderCode: cloudCode);
          }
        }
        return;
      } on PostgrestException catch (e) {
        // Only fallback to direct insert if RPC is missing on legacy database (PGRST202)
        // Never bypass stock or business logic validation errors!
        final isMissingRpc =
            e.code == 'PGRST202' || e.message.contains('Could not find');
        if (isMissingRpc) {
          try {
            final inserted = await _client
                .from('orders')
                .insert({
                  'store_id': storeId,
                  'customer_name': order.customerName,
                  'customer_phone': order.customerPhone,
                  'customer_email': order.customerEmail,
                  'delivery_address': order.deliveryAddress,
                  'total_amount': order.totalAmount,
                  'payment_method': order.paymentMethod,
                  'status': order.status.name,
                  'idempotency_key': idempotencyKey,
                })
                .select('id, order_code')
                .single();

            final cloudOrderId = inserted['id'] as String;
            if (inserted['order_code'] != null) {
              final idx = _orders.indexWhere((o) => o.id == order.id);
              if (idx >= 0) {
                _orders[idx] = _orders[idx].copyWith(
                  orderCode: inserted['order_code'] as String,
                );
              }
            }
            if (order.items.isNotEmpty) {
              await _client.from('order_items').insert(
                    order.items
                        .map((i) => {
                              'order_id': cloudOrderId,
                              'product_name': i.product.name,
                              'product_price': i.product.price,
                              'quantity': i.quantity,
                            })
                        .toList(),
                  );
            }
          } catch (_) {}
          return;
        }
        rethrow;
      } catch (_) {
        // Transient network failure / timeout: retry with backoff and jitter
        if (attempt < maxRetries) {
          final delayMs = 500 * attempt + (DateTime.now().millisecond % 200);
          await Future<void>.delayed(Duration(milliseconds: delayMs));
          continue;
        }
        // Exceeded retries: order is safely stored in local Drift DB for offline sync
      }
    }
  }

  @override
  void updateOrderStatus(String orderId, OrderStatus status) {
    _localFallback.updateOrderStatus(orderId, status);
    if (_cloudSynced) {
      final idx = _orders.indexWhere((o) => o.id == orderId);
      if (idx >= 0) {
        final old = _orders[idx];
        final next = [..._orders];
        next[idx] = Order(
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
        _orders = next;
      }
    }
    if (_uuidRegex.hasMatch(orderId)) {
      _client
          .from('orders')
          .update({'status': status.name})
          .eq('id', orderId)
          .catchError((_) {});
    }
  }

  // --- Storage: upload product image ---

  Future<String?> uploadProductImage(
    String productId,
    Uint8List bytes, {
    String extension = 'jpg',
  }) async {
    try {
      final cleanFolder =
          (activeStoreId ?? 'default').replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '');
      final cleanId = productId.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '');
      final cleanExt =
          extension.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
      final path =
          '$cleanFolder/${cleanId.isEmpty ? "prod" : cleanId}.${cleanExt.isEmpty ? "jpg" : cleanExt}';
      await _client.storage.from('product-images').uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(upsert: true),
          );
      return _client.storage.from('product-images').getPublicUrl(path);
    } catch (_) {
      return null;
    }
  }

  // --- Realtime: subscribe to new orders ---

  RealtimeChannel subscribeToOrders(void Function(Order newOrder) onNewOrder) {
    final sid = activeStoreId;
    final channel = _client.channel('orders-realtime');
    channel.onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'orders',
      filter: sid != null
          ? PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'store_id',
              value: sid,
            )
          : null,
      callback: (payload) async {
        final record = payload.newRecord;
        if (record.isEmpty) return;
        final orderId = record['id'] as String?;
        List<dynamic> itemsList = const [];
        if (orderId != null) {
          try {
            final fetched = await _client
                .from('order_items')
                .select()
                .eq('order_id', orderId)
                .timeout(const Duration(seconds: 5));
            itemsList = fetched as List<dynamic>;
          } catch (_) {}
        }
        final enriched = Map<String, dynamic>.from(record);
        enriched['order_items'] = itemsList;
        final order = _mapOrderRow(enriched);
        if (_cloudSynced && !_orders.any((o) => o.id == order.id)) {
          _orders = [order, ..._orders];
        }
        onNewOrder(order);
      },
    );
    return channel.subscribe();
  }

  Order _mapOrderRow(Map<String, dynamic> r) {
    final rawItems = (r['order_items'] as List?) ?? const [];
    final items = rawItems.map((i) {
      final m = i as Map<String, dynamic>;
      return CartItem(
        product: Product(
          id: (m['product_id'] as String?) ?? '',
          name: (m['product_name'] as String?) ?? '',
          price: (m['product_price'] as num?)?.toDouble() ?? 0.0,
          imageUrl: '',
          description: '',
          categoryId: '',
        ),
        quantity: (m['quantity'] as int?) ?? 1,
      );
    }).toList();

    final statusStr = (r['status'] as String?) ?? 'pending';
    final status = OrderStatus.values.firstWhere(
      (s) => s.name == statusStr,
      orElse: () => OrderStatus.pending,
    );

    return Order(
      id: r['id'] as String,
      orderCode: r['order_code'] as String?,
      customerName: (r['customer_name'] as String?) ?? '',
      customerPhone: (r['customer_phone'] as String?) ?? '',
      customerEmail: r['customer_email'] as String?,
      deliveryAddress: (r['delivery_address'] as String?) ?? '',
      items: items,
      totalAmount: (r['total_amount'] as num?)?.toDouble() ?? 0.0,
      status: status,
      paymentMethod: (r['payment_method'] as String?) ?? 'cod',
      createdAt: DateTime.tryParse((r['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

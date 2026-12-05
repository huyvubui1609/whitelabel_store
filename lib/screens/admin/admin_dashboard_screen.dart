import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/store_config.dart';
import '../../config/supabase_config.dart';
import '../../models/order.dart';
import '../../models/product.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/store_config_provider.dart';
import '../../services/supabase_store_service.dart';
import '../../widgets/pos_receipt_dialog.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  int _selectedTabIndex = 0;
  RealtimeChannel? _ordersChannel;
  Order? _activeAlertOrder;
  String _stockFilter = 'all';

  @override
  void initState() {
    super.initState();
    final service = ref.read(storeServiceProvider);
    if (service is SupabaseStoreService) {
      _ordersChannel = service.subscribeToOrders((newOrder) {
        if (!mounted) return;
        _triggerNewOrderAlert(newOrder);
      });
    }
  }

  void _triggerNewOrderAlert(Order newOrder) {
    // 1. Audio chime & tactile haptic alert for staff
    SystemSound.play(SystemSoundType.alert);
    HapticFeedback.heavyImpact();

    // 2. Refresh orders and overview metrics in realtime
    ref.invalidate(ordersNotifierProvider);

    // 3. Show top floating alert banner
    setState(() {
      _activeAlertOrder = newOrder;
    });

    // Auto-dismiss after 10 seconds
    Future.delayed(const Duration(seconds: 10), () {
      if (mounted && _activeAlertOrder?.id == newOrder.id) {
        setState(() => _activeAlertOrder = null);
      }
    });
  }

  @override
  void dispose() {
    _ordersChannel?.unsubscribe();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final config = ref.watch(activeStoreConfigProvider);

    final isMobile = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      appBar: AppBar(
        title: Text('${config.storeName} — Admin Console'),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              isMobile ? 'ADMIN' : 'DESKTOP ADMIN',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: colorScheme.onSurface,
              side: BorderSide(color: colorScheme.outlineVariant),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
            icon: Icon(Icons.storefront, size: 18, color: config.primaryColor),
            label: Text(
              config.storeName,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            onPressed: () => _showStoreSwitcherDialog(context, config),
          ),
          const SizedBox(width: 8),
          if (SupabaseConfig.isConfigured)
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Đăng xuất',
              onPressed: () =>
                  ref.read(merchantAuthProvider.notifier).signOut(),
            ),
          const SizedBox(width: 12),
        ],
      ),
      bottomNavigationBar: isMobile
          ? NavigationBar(
              selectedIndex: _selectedTabIndex,
              onDestinationSelected: (index) {
                setState(() => _selectedTabIndex = index);
              },
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: 'Tổng quan',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory_2),
                  label: 'Sản phẩm',
                ),
                NavigationDestination(
                  icon: Badge(
                    label: Text('${ref.watch(ordersNotifierProvider).length}'),
                    child: const Icon(Icons.receipt_long_outlined),
                  ),
                  selectedIcon: Badge(
                    label: Text('${ref.watch(ordersNotifierProvider).length}'),
                    child: const Icon(Icons.receipt_long),
                  ),
                  label: 'Đơn hàng',
                ),
              ],
            )
          : null,
      body: Stack(
        children: [
          isMobile
              ? IndexedStack(
                  index: _selectedTabIndex,
                  children: [
                    _buildOverviewTab(config),
                    _buildProductManagementTab(config),
                    _buildOrderManagementTab(config),
                  ],
                )
              : Row(
                  children: [
                    // Desktop Navigation Rail
                    NavigationRail(
                      selectedIndex: _selectedTabIndex,
                      onDestinationSelected: (index) {
                        setState(() => _selectedTabIndex = index);
                      },
                      labelType: NavigationRailLabelType.all,
                      minWidth: 90,
                      destinations: [
                        const NavigationRailDestination(
                          icon: Icon(Icons.dashboard_outlined),
                          selectedIcon: Icon(Icons.dashboard),
                          label: Text('Tổng quan'),
                        ),
                        const NavigationRailDestination(
                          icon: Icon(Icons.inventory_2_outlined),
                          selectedIcon: Icon(Icons.inventory_2),
                          label: Text('Sản phẩm'),
                        ),
                        NavigationRailDestination(
                          icon: Badge(
                            label:
                                Text('${ref.watch(ordersNotifierProvider).length}'),
                            child: const Icon(Icons.receipt_long_outlined),
                          ),
                          selectedIcon: Badge(
                            label:
                                Text('${ref.watch(ordersNotifierProvider).length}'),
                            child: const Icon(Icons.receipt_long),
                          ),
                          label: const Text('Đơn hàng'),
                        ),
                      ],
                    ),
                    const VerticalDivider(thickness: 1, width: 1),

                    // Main Admin Content Area
                    Expanded(
                      child: IndexedStack(
                        index: _selectedTabIndex,
                        children: [
                          _buildOverviewTab(config),
                          _buildProductManagementTab(config),
                          _buildOrderManagementTab(config),
                        ],
                      ),
                    ),
                  ],
                ),
          if (_activeAlertOrder != null)
            _buildRealtimeAlertBanner(_activeAlertOrder!, config),
        ],
      ),
    );
  }

  // TAB 1: OVERVIEW & STATS
  Widget _buildOverviewTab(StoreConfig config) {
    final products = ref.watch(productsProvider());
    final orders = ref.watch(ordersNotifierProvider);
    final totalRevenue = orders.fold(0.0, (sum, o) => sum + o.totalAmount);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bảng Quản Trị Cửa Hàng',
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          Text(
            'Quản trị tập trung danh mục, sản phẩm, và đơn hàng trên môi trường Desktop.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
          ),
          const SizedBox(height: 24),

          // Stat Cards Grid
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _buildStatCard(
                title: 'Tổng sản phẩm',
                value: '${products.length}',
                icon: Icons.inventory,
                color: Colors.blue,
              ),
              _buildStatCard(
                title: 'Tổng đơn hàng',
                value: '${orders.length}',
                icon: Icons.shopping_bag,
                color: Colors.orange,
              ),
              _buildStatCard(
                title: 'Doanh thu mẫu',
                value:
                    '${totalRevenue.toStringAsFixed(0)} ${config.currencySymbol}',
                icon: Icons.monetization_on,
                color: Colors.green,
              ),
              _buildStatCard(
                title: 'Loại cửa hàng',
                value: config.storeType.name.toUpperCase(),
                icon: Icons.storefront,
                color: Colors.purple,
              ),
            ],
          ),
          const SizedBox(height: 32),

          // Active Store Branding Info Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.info_outline, color: Colors.blue),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Thông Tin Cấu Hình White-Label Hiện Tại',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  _buildConfigRow('Tên thương hiệu:', config.storeName),
                  _buildConfigRow('Khẩu hiệu (Slogan):', config.slogan),
                  _buildConfigRow('Hotline CSKH:', config.hotline),
                  _buildConfigRow('Đơn vị tiền tệ:', config.currencySymbol),
                  _buildConfigRow(
                      'Mã màu nhận diện:', '#${config.primaryColorHex}'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return SizedBox(
      width: 240,
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade600)),
                    const SizedBox(height: 4),
                    Text(value,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConfigRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 180,
            child: Text(label,
                style: TextStyle(
                    color: Colors.grey.shade700, fontWeight: FontWeight.w500)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  // TAB 2: PRODUCT MANAGEMENT (CRUD)
  Widget _buildProductManagementTab(StoreConfig config) {
    final products = ref.watch(productsProvider());
    final colorScheme = Theme.of(context).colorScheme;

    final lowStockCount = products.where((p) => p.isLowStock).length;
    final outOfStockCount = products.where((p) => p.isOutOfStock).length;

    final displayedProducts = products.where((p) {
      if (_stockFilter == 'low') return p.isLowStock;
      if (_stockFilter == 'out') return p.isOutOfStock;
      return true;
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Danh Sách Sản Phẩm (${products.length})',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _showAddProductDialog(config),
                icon: const Icon(Icons.add),
                label: const Text('Thêm Sản Phẩm Mới'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Stock status filter chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text('Tất cả (${products.length})'),
                selected: _stockFilter == 'all',
                onSelected: (_) => setState(() => _stockFilter = 'all'),
              ),
              ChoiceChip(
                avatar: const Icon(
                  Icons.warning_amber_rounded,
                  size: 16,
                  color: Colors.amber,
                ),
                label: Text('Sắp hết hàng ($lowStockCount)'),
                selected: _stockFilter == 'low',
                selectedColor: Colors.amber.shade100,
                onSelected: (_) => setState(() => _stockFilter = 'low'),
              ),
              ChoiceChip(
                avatar: const Icon(
                  Icons.error_outline,
                  size: 16,
                  color: Colors.red,
                ),
                label: Text('Hết hàng ($outOfStockCount)'),
                selected: _stockFilter == 'out',
                selectedColor: Colors.red.shade100,
                onSelected: (_) => setState(() => _stockFilter = 'out'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: displayedProducts.isEmpty
                ? const Center(
                    child: Text('Không có sản phẩm nào phù hợp bộ lọc'),
                  )
                : Card(
                    child: ListView.separated(
                      itemCount: displayedProducts.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final product = displayedProducts[index];
                        return ListTile(
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: CachedNetworkImage(
                              imageUrl: product.imageUrl,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              placeholder: (ctx, url) => const SizedBox(
                                width: 48,
                                height: 48,
                                child: Center(
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  ),
                                ),
                              ),
                              errorWidget: (ctx, url, err) => Container(
                                width: 48,
                                height: 48,
                                color: colorScheme.surfaceContainerHighest,
                                child: const Icon(Icons.broken_image),
                              ),
                            ),
                          ),
                          title: Text(
                            product.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${product.price.toStringAsFixed(0)} ${config.currencySymbol} • Danh mục: ${product.categoryId}',
                              ),
                              const SizedBox(height: 4),
                              _buildAdminStockBadge(product),
                            ],
                          ),
                          isThreeLine: true,
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red),
                            tooltip: 'Xóa sản phẩm',
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Xác nhận xóa sản phẩm'),
                                  content: Text(
                                    'Bạn có chắc chắn muốn xóa "${product.name}" không? Thao tác này không thể hoàn tác.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx),
                                      child: const Text('Hủy'),
                                    ),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.red,
                                        foregroundColor: Colors.white,
                                      ),
                                      onPressed: () {
                                        Navigator.pop(ctx);
                                        ref
                                            .read(storeServiceProvider)
                                            .deleteProduct(product.id);
                                        ref.invalidate(productsProvider);
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content:
                                                Text('Đã xóa ${product.name}'),
                                          ),
                                        );
                                      },
                                      child: const Text('Xóa'),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminStockBadge(Product product) {
    if (product.isOutOfStock) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.red.shade300),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 12, color: Colors.red.shade700),
            const SizedBox(width: 4),
            Text(
              'HẾT HÀNG (Kho: 0)',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.red.shade800,
              ),
            ),
          ],
        ),
      );
    }
    if (product.isLowStock) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.amber.shade50,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.amber.shade300),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.warning_amber_rounded,
                size: 12, color: Colors.amber.shade800),
            const SizedBox(width: 4),
            Text(
              'CẢNH BÁO: Còn ${product.stockQuantity} món',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.amber.shade900,
              ),
            ),
          ],
        ),
      );
    }
    return Text(
      'Tồn kho: ${product.stockQuantity}',
      style: const TextStyle(fontSize: 11, color: Colors.black54),
    );
  }

  void _showAddProductDialog(StoreConfig config) {
    showDialog(
      context: context,
      builder: (ctx) => _AddProductDialog(
        currencySymbol: config.currencySymbol,
        defaultCategoryId: ref.read(categoriesProvider).isNotEmpty
            ? ref.read(categoriesProvider).first.id
            : 'c_default',
        onUploadImage: (productId, bytes, ext) async {
          final service = ref.read(storeServiceProvider);
          if (service is SupabaseStoreService) {
            return service.uploadProductImage(productId, bytes, extension: ext);
          }
          return null;
        },
        onSave: (newProduct) {
          ref.read(storeServiceProvider).addProduct(newProduct);
          ref.invalidate(productsProvider);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Đã thêm sản phẩm ${newProduct.name}!')),
          );
        },
      ),
    );
  }

  // TAB 3: ORDER MANAGEMENT
  Widget _buildOrderManagementTab(StoreConfig config) {
    final orders = ref.watch(ordersNotifierProvider);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quản Lý Đơn Hàng (${orders.length})',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: orders.isEmpty
                ? const Center(child: Text('Chưa có đơn hàng nào'))
                : Card(
                    child: ListView.separated(
                      itemCount: orders.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final order = orders[index];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _getStatusColor(order.status)
                                .withValues(alpha: 0.2),
                            child: Icon(_getStatusIcon(order.status),
                                color: _getStatusColor(order.status), size: 20),
                          ),
                          title: Text(
                            '${order.displayCode} — ${order.customerName} (${order.customerPhone})',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'Địa chỉ: ${order.deliveryAddress}\nTổng tiền: ${order.totalAmount.toStringAsFixed(0)} ${config.currencySymbol} • TT: ${order.paymentMethod == 'bank_transfer' ? 'Chuyển khoản (VietQR)' : 'Tiền mặt (COD)'}',
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.receipt_long,
                                    color: Colors.blueGrey),
                                tooltip: 'In phiếu giao hàng (POS)',
                                onPressed: () {
                                  showDialog(
                                    context: context,
                                    builder: (ctx) =>
                                        PosReceiptDialog(order: order),
                                  );
                                },
                              ),
                              const SizedBox(width: 6),
                              DropdownButton<OrderStatus>(
                                value: order.status,
                                underline: const SizedBox(),
                                onChanged: (newStatus) {
                                  if (newStatus != null) {
                                    ref
                                        .read(ordersNotifierProvider.notifier)
                                        .updateStatus(order.id, newStatus);
                                  }
                                },
                                items: OrderStatus.values.map((status) {
                                  return DropdownMenuItem(
                                    value: status,
                                    child: Text(_getStatusText(status)),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return Colors.orange;
      case OrderStatus.confirmed:
        return Colors.blue;
      case OrderStatus.shipping:
        return Colors.indigo;
      case OrderStatus.completed:
        return Colors.green;
      case OrderStatus.cancelled:
        return Colors.red;
    }
  }

  IconData _getStatusIcon(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return Icons.hourglass_top;
      case OrderStatus.confirmed:
        return Icons.check_circle_outline;
      case OrderStatus.shipping:
        return Icons.local_shipping;
      case OrderStatus.completed:
        return Icons.done_all;
      case OrderStatus.cancelled:
        return Icons.cancel_outlined;
    }
  }

  String _getStatusText(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return 'Chờ duyệt';
      case OrderStatus.confirmed:
        return 'Đã xác nhận';
      case OrderStatus.shipping:
        return 'Đang giao';
      case OrderStatus.completed:
        return 'Hoàn thành';
      case OrderStatus.cancelled:
        return 'Đã hủy';
    }
  }

  Widget _buildRealtimeAlertBanner(Order order, StoreConfig config) {
    return Positioned(
      top: 16,
      left: 16,
      right: 16,
      child: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(12),
        color: const Color(0xFF1E293B), // High-contrast slate
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: config.secondaryColor, width: 2),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: config.secondaryColor.withAlpha(50),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.notifications_active,
                  color: config.secondaryColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          'ĐƠN HÀNG MỚI: ${order.displayCode}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.shade700,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '${order.totalAmount.toStringAsFixed(0)} ${config.currencySymbol}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Khách: ${order.customerName} (${order.customerPhone}) • ${order.items.length} món',
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: config.primaryColor,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                onPressed: () {
                  setState(() {
                    _activeAlertOrder = null;
                    _selectedTabIndex = 2; // Jump to Orders tab
                  });
                  showDialog(
                    context: context,
                    builder: (ctx) => PosReceiptDialog(order: order),
                  );
                },
                icon: const Icon(Icons.receipt_long, size: 16),
                label: const Text(
                  'Xem chi tiết ngay',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white70, size: 18),
                tooltip: 'Đóng thông báo',
                onPressed: () => setState(() => _activeAlertOrder = null),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showStoreSwitcherDialog(
    BuildContext context,
    StoreConfig currentConfig,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.storefront, color: Colors.blueGrey),
            SizedBox(width: 8),
            Text('Chuyển đổi thương hiệu (Multi-Store)'),
          ],
        ),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Chọn thương hiệu để điều hành. Giao diện, danh mục, sản phẩm, đơn hàng và tài khoản ngân hàng thụ hưởng sẽ đồng bộ tức thì.',
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
                const SizedBox(height: 16),
                ...[
                  StoreConfig.sweetStore,
                  StoreConfig.coffeeShop,
                  StoreConfig.fashionStore,
                  StoreConfig.groceryStore,
                ].map((store) {
                  final isSelected = store.storeName == currentConfig.storeName;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? store.primaryColor.withAlpha(20)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected
                            ? store.primaryColor
                            : Colors.grey.shade300,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: store.primaryColor,
                        child: Icon(
                          store.storeType == StoreType.bakery
                              ? Icons.cake
                              : store.storeType == StoreType.coffee
                                  ? Icons.local_cafe
                                  : store.storeType == StoreType.fashion
                                      ? Icons.checkroom
                                      : Icons.local_grocery_store,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        store.storeName,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color:
                              isSelected ? store.primaryColor : Colors.black87,
                        ),
                      ),
                      subtitle: Text(
                        '${store.slogan}\nNgân hàng: ${store.bankCode} - ${store.bankAccountNumber} (${store.bankAccountHolder})',
                        style: const TextStyle(fontSize: 11),
                      ),
                      trailing: isSelected
                          ? Icon(Icons.check_circle, color: store.primaryColor)
                          : null,
                      onTap: () {
                        Navigator.pop(ctx);
                        ref
                            .read(activeStoreConfigProvider.notifier)
                            .switchStore(store);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Đã chuyển sang: ${store.storeName}'),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }
}

class _AddProductDialog extends StatefulWidget {
  final String currencySymbol;
  final String defaultCategoryId;
  final Future<String?> Function(String productId, Uint8List bytes, String ext)?
      onUploadImage;
  final ValueChanged<Product> onSave;

  const _AddProductDialog({
    required this.currencySymbol,
    required this.defaultCategoryId,
    this.onUploadImage,
    required this.onSave,
  });

  @override
  State<_AddProductDialog> createState() => _AddProductDialogState();
}

class _AddProductDialogState extends State<_AddProductDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController(text: '100');
  final _descController = TextEditingController();
  Uint8List? _pickedImageBytes;
  String _pickedImageExt = 'jpg';
  bool _isUploading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final file =
        await picker.pickImage(source: ImageSource.gallery, maxWidth: 1024);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final parts = file.name.split('.');
    setState(() {
      _pickedImageBytes = bytes;
      _pickedImageExt = parts.length > 1 ? parts.last.toLowerCase() : 'jpg';
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isUploading = true);

    final productId = 'p_${DateTime.now().microsecondsSinceEpoch}';
    var imageUrl =
        'https://images.unsplash.com/photo-1555507036-ab1f4038808a?w=500';
    if (_pickedImageBytes != null && widget.onUploadImage != null) {
      final uploaded = await widget.onUploadImage!(
        productId,
        _pickedImageBytes!,
        _pickedImageExt,
      );
      if (uploaded != null && uploaded.isNotEmpty) {
        imageUrl = uploaded;
      }
    }

    if (!mounted) return;
    final newProduct = Product(
      id: productId,
      name: _nameController.text.trim(),
      price: double.parse(_priceController.text.trim()),
      imageUrl: imageUrl,
      description: _descController.text.trim(),
      categoryId: widget.defaultCategoryId,
      stockQuantity: int.tryParse(_stockController.text.trim()) ?? 100,
    );
    widget.onSave(newProduct);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Thêm sản phẩm mới'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                      labelText: 'Tên sản phẩm', border: OutlineInputBorder()),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Vui lòng nhập tên sản phẩm'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Giá bán (${widget.currencySymbol})',
                    border: const OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final price = double.tryParse(v?.trim() ?? '');
                    if (price == null || price <= 0) {
                      return 'Vui lòng nhập giá hợp lệ (> 0)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _stockController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Số lượng tồn kho',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final qty = int.tryParse(v?.trim() ?? '');
                    if (qty == null || qty < 0) {
                      return 'Vui lòng nhập số lượng tồn kho hợp lệ (>= 0)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                      labelText: 'Mô tả tóm tắt', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    SizedBox(
                      height: 44,
                      child: OutlinedButton.icon(
                        onPressed: _isUploading ? null : _pickImage,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Chọn ảnh từ máy'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (_pickedImageBytes != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.memory(
                          _pickedImageBytes!,
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _isUploading ? null : () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(minimumSize: const Size(80, 44)),
          onPressed: _isUploading ? null : _save,
          child: _isUploading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Lưu'),
        ),
      ],
    );
  }
}

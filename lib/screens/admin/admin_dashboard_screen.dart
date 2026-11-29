import 'package:flutter/material.dart';
import '../../config/store_config.dart';
import '../../models/order.dart';
import '../../models/product.dart';
import '../../services/store_service.dart';

class AdminDashboardScreen extends StatefulWidget {
  final StoreConfig config;
  final StoreService storeService;
  final ValueChanged<StoreConfig> onSwitchStore;

  const AdminDashboardScreen({
    super.key,
    required this.config,
    required this.storeService,
    required this.onSwitchStore,
  });

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _selectedTabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.config.storeName} — Admin Console'),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'DESKTOP ADMIN',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<StoreConfig>(
            icon: const Icon(Icons.store),
            tooltip: 'Chọn cấu hình White-Label',
            onSelected: (config) {
              widget.onSwitchStore(config);
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: StoreConfig.sweetStore,
                child: Text('Tiệm Bánh Kẹo (Sweet Store)'),
              ),
              const PopupMenuItem(
                value: StoreConfig.coffeeShop,
                child: Text('Quán Cà Phê (Aura Coffee)'),
              ),
              const PopupMenuItem(
                value: StoreConfig.fashionStore,
                child: Text('Shop Thời Trang (Urban Style)'),
              ),
            ],
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Row(
        children: [
          // Desktop Navigation Rail
          NavigationRail(
            selectedIndex: _selectedTabIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedTabIndex = index);
            },
            labelType: NavigationRailLabelType.all,
            minWidth: 90,
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: Text('Tổng quan'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.inventory_2_outlined),
                selectedIcon: Icon(Icons.inventory_2),
                label: Text('Sản phẩm'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long),
                label: Text('Đơn hàng'),
              ),
            ],
          ),
          const VerticalDivider(thickness: 1, width: 1),

          // Main Admin Content Area
          Expanded(
            child: IndexedStack(
              index: _selectedTabIndex,
              children: [
                _buildOverviewTab(),
                _buildProductManagementTab(),
                _buildOrderManagementTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // TAB 1: OVERVIEW & STATS
  Widget _buildOverviewTab() {
    final products = widget.storeService.products;
    final orders = widget.storeService.orders;
    final totalRevenue = orders.fold(0.0, (sum, o) => sum + o.totalAmount);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bảng Quản Trị Cửa Hàng',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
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
                value: '${totalRevenue.toStringAsFixed(0)} ${widget.config.currencySymbol}',
                icon: Icons.monetization_on,
                color: Colors.green,
              ),
              _buildStatCard(
                title: 'Loại cửa hàng',
                value: widget.config.storeType.name.toUpperCase(),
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
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  _buildConfigRow('Tên thương hiệu:', widget.config.storeName),
                  _buildConfigRow('Khẩu hiệu (Slogan):', widget.config.slogan),
                  _buildConfigRow('Hotline CSKH:', widget.config.hotline),
                  _buildConfigRow('Đơn vị tiền tệ:', widget.config.currencySymbol),
                  _buildConfigRow('Mã màu nhận diện:', '#${widget.config.primaryColorHex}'),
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
                    Text(title, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                    const SizedBox(height: 4),
                    Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
            child: Text(label, style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w500)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  // TAB 2: PRODUCT MANAGEMENT (CRUD)
  Widget _buildProductManagementTab() {
    final products = widget.storeService.products;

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
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              ElevatedButton.icon(
                onPressed: _showAddProductDialog,
                icon: const Icon(Icons.add),
                label: const Text('Thêm Sản Phẩm Mới'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: products.isEmpty
                ? const Center(child: Text('Chưa có sản phẩm nào'))
                : Card(
                    child: ListView.separated(
                      itemCount: products.length,
                      separatorBuilder: (context, index) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final product = products[index];
                        return ListTile(
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.network(
                              product.imageUrl,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              errorBuilder: (ctx, err, stack) =>
                                  Container(width: 48, height: 48, color: Colors.grey.shade300, child: const Icon(Icons.image)),
                            ),
                          ),
                          title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                            '${product.price.toStringAsFixed(0)} ${widget.config.currencySymbol} • Danh mục: ${product.categoryId}',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            tooltip: 'Xóa sản phẩm',
                            onPressed: () {
                              setState(() {
                                widget.storeService.deleteProduct(product.id);
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Đã xóa ${product.name}')),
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

  void _showAddProductDialog() {
    final nameController = TextEditingController();
    final priceController = TextEditingController();
    final descController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thêm sản phẩm mới'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Tên sản phẩm', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: priceController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Giá bán (${widget.config.currencySymbol})',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Mô tả tóm tắt', border: OutlineInputBorder()),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              final price = double.tryParse(priceController.text) ?? 0.0;
              if (name.isNotEmpty && price > 0) {
                final newProduct = Product(
                  id: 'p_${DateTime.now().millisecondsSinceEpoch}',
                  name: name,
                  price: price,
                  imageUrl: 'https://images.unsplash.com/photo-1555507036-ab1f4038808a?w=500',
                  description: descController.text.trim(),
                  categoryId: widget.storeService.categories.isNotEmpty
                      ? widget.storeService.categories.first.id
                      : 'c_default',
                );
                setState(() {
                  widget.storeService.addProduct(newProduct);
                });
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Đã thêm sản phẩm $name!')),
                );
              }
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  // TAB 3: ORDER MANAGEMENT
  Widget _buildOrderManagementTab() {
    final orders = widget.storeService.orders;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quản Lý Đơn Hàng (${orders.length})',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: orders.isEmpty
                ? const Center(child: Text('Chưa có đơn hàng nào'))
                : Card(
                    child: ListView.separated(
                      itemCount: orders.length,
                      separatorBuilder: (context, index) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final order = orders[index];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _getStatusColor(order.status).withValues(alpha: 0.2),
                            child: Icon(_getStatusIcon(order.status), color: _getStatusColor(order.status), size: 20),
                          ),
                          title: Text(
                            '${order.id} — ${order.customerName} (${order.customerPhone})',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'Địa chỉ: ${order.deliveryAddress}\nTổng tiền: ${order.totalAmount.toStringAsFixed(0)} ${widget.config.currencySymbol}',
                          ),
                          isThreeLine: true,
                          trailing: DropdownButton<OrderStatus>(
                            value: order.status,
                            underline: const SizedBox(),
                            onChanged: (newStatus) {
                              if (newStatus != null) {
                                setState(() {
                                  widget.storeService.updateOrderStatus(order.id, newStatus);
                                });
                              }
                            },
                            items: OrderStatus.values.map((status) {
                              return DropdownMenuItem(
                                value: status,
                                child: Text(_getStatusText(status)),
                              );
                            }).toList(),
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
}

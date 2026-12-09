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

    final scaffold = Scaffold(
      appBar: AppBar(
        title: Text(
          '${config.storeName} — Admin Console',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(
          bottom: BorderSide(color: colorScheme.outlineVariant),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            child: Text(
              isMobile ? 'ADMIN' : 'DESKTOP ADMIN',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurfaceVariant,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 38,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: colorScheme.onSurface,
                side: BorderSide(color: colorScheme.outlineVariant),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              icon: Icon(Icons.storefront, size: 18, color: config.primaryColor),
              label: Text(
                config.storeName,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              onPressed: () => _showStoreSwitcherDialog(context, config),
            ),
          ),
          const SizedBox(width: 8),
          if (SupabaseConfig.isConfigured)
            IconButton(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: const Icon(Icons.logout, size: 20),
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
                      minWidth: 96,
                      backgroundColor: colorScheme.surface,
                      indicatorColor: config.primaryColor.withValues(alpha: 0.12),
                      selectedIconTheme: IconThemeData(color: config.primaryColor),
                      unselectedIconTheme: IconThemeData(color: colorScheme.onSurfaceVariant),
                      selectedLabelTextStyle: TextStyle(
                        color: config.primaryColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      unselectedLabelTextStyle: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                      ),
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
                            backgroundColor: config.primaryColor,
                            label:
                                Text('${ref.watch(ordersNotifierProvider).length}'),
                            child: const Icon(Icons.receipt_long_outlined),
                          ),
                          selectedIcon: Badge(
                            backgroundColor: config.primaryColor,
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

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): () {
          _showAddProductDialog(config);
        },
        const SingleActivator(LogicalKeyboardKey.keyN, meta: true): () {
          _showAddProductDialog(config);
        },
        const SingleActivator(LogicalKeyboardKey.digit1, control: true): () {
          setState(() => _selectedTabIndex = 0);
        },
        const SingleActivator(LogicalKeyboardKey.digit2, control: true): () {
          setState(() => _selectedTabIndex = 1);
        },
        const SingleActivator(LogicalKeyboardKey.digit3, control: true): () {
          setState(() => _selectedTabIndex = 2);
        },
        const SingleActivator(LogicalKeyboardKey.digit1, meta: true): () {
          setState(() => _selectedTabIndex = 0);
        },
        const SingleActivator(LogicalKeyboardKey.digit2, meta: true): () {
          setState(() => _selectedTabIndex = 1);
        },
        const SingleActivator(LogicalKeyboardKey.digit3, meta: true): () {
          setState(() => _selectedTabIndex = 2);
        },
      },
      child: Focus(
        autofocus: true,
        child: scaffold,
      ),
    );
  }

  String _formatNumber(num value) {
    final str = value.toStringAsFixed(0);
    return str.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
  }

  // TAB 1: OVERVIEW & STATS
  Widget _buildOverviewTab(StoreConfig config) {
    final products = ref.watch(productsProvider());
    final orders = ref.watch(ordersNotifierProvider);
    final totalRevenue = orders.fold(0.0, (sum, o) => sum + o.totalAmount);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final statCards = Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _buildStatCard(
          title: 'Tổng sản phẩm',
          value: '${products.length}',
          icon: Icons.inventory_2_outlined,
          color: const Color(0xFF2563EB),
        ),
        _buildStatCard(
          title: 'Tổng đơn hàng',
          value: '${orders.length}',
          icon: Icons.receipt_long_outlined,
          color: const Color(0xFFEA580C),
        ),
        _buildStatCard(
          title: 'Doanh thu mẫu',
          value:
              '${_formatNumber(totalRevenue)} ${config.currencySymbol}',
          icon: Icons.monetization_on_outlined,
          color: const Color(0xFF16A34A),
        ),
        _buildStatCard(
          title: 'Loại cửa hàng',
          value: config.storeType.name.toUpperCase(),
          icon: Icons.storefront_outlined,
          color: const Color(0xFF7C3AED),
        ),
      ],
    );

    final configCard = Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.tune, color: colorScheme.onSurfaceVariant, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Thông Tin Cấu Hình White-Label Hiện Tại',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          Divider(height: 24, color: colorScheme.outlineVariant),
          _buildConfigRow('Tên thương hiệu:', config.storeName),
          _buildConfigRow('Khẩu hiệu (Slogan):', config.slogan),
          _buildConfigRow('Hotline CSKH:', config.hotline),
          _buildConfigRow('Đơn vị tiền tệ:', config.currencySymbol),
          _buildConfigRow(
              'Mã màu nhận diện:', '#${config.primaryColorHex}'),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 960;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bảng Quản Trị Cửa Hàng',
                style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Quản trị tập trung danh mục, sản phẩm, và đơn hàng trên môi trường Desktop.',
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 24),
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          statCards,
                          const SizedBox(height: 24),
                          _buildQuickActionsCard(config, orders.length),
                        ],
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 2,
                      child: configCard,
                    ),
                  ],
                )
              else ...[
                statCards,
                const SizedBox(height: 24),
                _buildQuickActionsCard(config, orders.length),
                const SizedBox(height: 24),
                configCard,
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuickActionsCard(StoreConfig config, int orderCount) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bolt_outlined, color: config.primaryColor, size: 20),
              const SizedBox(width: 8),
              Text(
                'Thao Tác & Lối Tắt Nhanh (Shortcuts)',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
          Divider(height: 24, color: colorScheme.outlineVariant),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: config.primaryColor,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(140, 42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Thêm sản phẩm (Ctrl+N)'),
                onPressed: () => _showAddProductDialog(config),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.onSurface,
                  side: BorderSide(color: colorScheme.outlineVariant),
                  minimumSize: const Size(140, 42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.receipt_long, size: 18),
                label: Text('Xem $orderCount đơn hàng (Ctrl+3)'),
                onPressed: () => setState(() => _selectedTabIndex = 2),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.onSurface,
                  side: BorderSide(color: colorScheme.outlineVariant),
                  minimumSize: const Size(140, 42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.inventory_2, size: 18),
                label: const Text('Kho sản phẩm (Ctrl+2)'),
                onPressed: () => setState(() => _selectedTabIndex = 1),
              ),
            ],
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: 240,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfigRow(String label, String value) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 180,
            child: Text(
              label,
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: colorScheme.onSurface,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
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
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                ),
              ),
              SizedBox(
                height: 40,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: config.primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  onPressed: () => _showAddProductDialog(config),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Thêm Sản Phẩm Mới'),
                ),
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
                side: const BorderSide(color: Color(0xFFCBD5E1)),
                selectedColor: config.primaryColor.withValues(alpha: 0.12),
                onSelected: (_) => setState(() => _stockFilter = 'all'),
              ),
              ChoiceChip(
                avatar: const Icon(
                  Icons.warning_amber_rounded,
                  size: 16,
                  color: Color(0xFFD97706),
                ),
                label: Text('Sắp hết hàng ($lowStockCount)'),
                selected: _stockFilter == 'low',
                side: const BorderSide(color: Color(0xFFFDE68A)),
                selectedColor: const Color(0xFFFFFBEB),
                onSelected: (_) => setState(() => _stockFilter = 'low'),
              ),
              ChoiceChip(
                avatar: const Icon(
                  Icons.error_outline,
                  size: 16,
                  color: Color(0xFFDC2626),
                ),
                label: Text('Hết hàng ($outOfStockCount)'),
                selected: _stockFilter == 'out',
                side: const BorderSide(color: Color(0xFFFECACA)),
                selectedColor: const Color(0xFFFEF2F2),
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
                : Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: ListView.separated(
                        itemCount: displayedProducts.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1, color: Color(0xFFF1F5F9)),
                        itemBuilder: (context, index) {
                          final product = displayedProducts[index];
                          return ListTile(
                            leading: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(7),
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
                                    child: const Icon(Icons.broken_image, size: 20),
                                  ),
                                ),
                              ),
                            ),
                            title: Text(
                              product.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 2),
                                Text(
                                  '${_formatNumber(product.price)} ${config.currencySymbol} • Danh mục: ${product.categoryId}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF475569),
                                    fontFeatures: [FontFeature.tabularFigures()],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                _buildAdminStockBadge(product),
                              ],
                            ),
                            isThreeLine: true,
                            trailing: IconButton(
                              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                              icon: const Icon(Icons.delete_outline,
                                  color: Color(0xFFDC2626), size: 20),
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
                                          backgroundColor: const Color(0xFFDC2626),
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
          ),
        ],
      ),
    );
  }

  Widget _buildAdminStockBadge(Product product) {
    if (product.isOutOfStock) {
      return Semantics(
        liveRegion: true,
        label: 'Cảnh báo hết hàng trong kho: 0',
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFFECACA)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 12, color: Color(0xFFDC2626)),
              SizedBox(width: 4),
              Text(
                'HẾT HÀNG (Kho: 0)',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF991B1B),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (product.isLowStock) {
      return Semantics(
        liveRegion: true,
        label: 'Cảnh báo sắp hết hàng: còn ${product.stockQuantity} món',
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFFDE68A)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.warning_amber_rounded,
                  size: 12, color: Color(0xFFD97706)),
              const SizedBox(width: 4),
              Text(
                'CẢNH BÁO: Còn ${product.stockQuantity} món',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF92400E),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Text(
      'Tồn kho: ${product.stockQuantity}',
      style: const TextStyle(
        fontSize: 12,
        color: Color(0xFF64748B),
        fontFeatures: [FontFeature.tabularFigures()],
      ),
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
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: orders.isEmpty
                ? const Center(child: Text('Chưa có đơn hàng nào'))
                : Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: ListView.separated(
                        itemCount: orders.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1, color: Color(0xFFF1F5F9)),
                        itemBuilder: (context, index) {
                          final order = orders[index];
                          final statusColor = _getStatusColor(order.status);
                          return ListTile(
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(_getStatusIcon(order.status),
                                  color: statusColor, size: 20),
                            ),
                            title: Text(
                              '${order.displayCode} — ${order.customerName} (${order.customerPhone})',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            subtitle: Text(
                              'Địa chỉ: ${order.deliveryAddress}\nTổng tiền: ${_formatNumber(order.totalAmount)} ${config.currencySymbol} • TT: ${order.paymentMethod == 'bank_transfer' ? 'Chuyển khoản (VietQR)' : 'Tiền mặt (COD)'}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF475569),
                                height: 1.4,
                              ),
                            ),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                                  icon: const Icon(Icons.receipt_long_outlined,
                                      color: Color(0xFF475569)),
                                  tooltip: 'In phiếu giao hàng (POS)',
                                  onPressed: () {
                                    showDialog(
                                      context: context,
                                      builder: (ctx) =>
                                          PosReceiptDialog(order: order),
                                    );
                                  },
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  height: 38,
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: const Color(0xFFCBD5E1)),
                                  ),
                                  child: DropdownButton<OrderStatus>(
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
                                        child: Text(
                                          _getStatusText(status),
                                          style: const TextStyle(fontSize: 13),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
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
        return const Color(0xFFD97706);
      case OrderStatus.confirmed:
        return const Color(0xFF2563EB);
      case OrderStatus.shipping:
        return const Color(0xFF7C3AED);
      case OrderStatus.completed:
        return const Color(0xFF16A34A);
      case OrderStatus.cancelled:
        return const Color(0xFFDC2626);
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
        elevation: 6,
        shadowColor: Colors.black26,
        borderRadius: BorderRadius.circular(12),
        color: const Color(0xFF0F172A),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: config.primaryColor, width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: config.primaryColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.notifications_active,
                  color: config.primaryColor,
                  size: 22,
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
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF16A34A),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '${_formatNumber(order.totalAmount)} ${config.currencySymbol}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Khách: ${order.customerName} (${order.customerPhone}) • ${order.items.length} món',
                      style:
                          const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 40,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: config.primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14),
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
              ),
              const SizedBox(width: 4),
              IconButton(
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                icon: const Icon(Icons.close, color: Color(0xFF94A3B8), size: 18),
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
            Icon(Icons.storefront, color: Color(0xFF475569)),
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
                  style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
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
                          ? store.primaryColor.withValues(alpha: 0.08)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected
                            ? store.primaryColor
                            : const Color(0xFFE2E8F0),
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
                              isSelected ? store.primaryColor : const Color(0xFF0F172A),
                        ),
                      ),
                      subtitle: Text(
                        '${store.slogan}\nNgân hàng: ${store.bankCode} - ${store.bankAccountNumber} (${store.bankAccountHolder})',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF475569)),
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
            style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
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
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      title: const Text('Thêm sản phẩm mới'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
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

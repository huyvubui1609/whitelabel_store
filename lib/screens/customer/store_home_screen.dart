import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/store_config.dart';
import '../../config/supabase_config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/store_config_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/product_card.dart';
import '../../widgets/search_bar_widget.dart';
import '../admin/admin_dashboard_screen.dart';
import '../admin/merchant_login_screen.dart';
import 'cart_screen.dart';
import 'product_detail_screen.dart';

class StoreHomeScreen extends ConsumerStatefulWidget {
  const StoreHomeScreen({super.key});

  @override
  ConsumerState<StoreHomeScreen> createState() => _StoreHomeScreenState();
}

class _StoreHomeScreenState extends ConsumerState<StoreHomeScreen> {
  String? _selectedCategoryId;
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(activeStoreConfigProvider);
    final categories = ref.watch(categoriesProvider);
    final cartItems = ref.watch(cartNotifierProvider);
    final isSearching = _searchQuery.isNotEmpty;
    final filteredProducts = ref.watch(
      productsProvider(
        categoryId: isSearching ? null : _selectedCategoryId,
        query: isSearching ? _searchQuery : null,
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(config.storeName),
        actions: [
          // White-label store preset switcher
          PopupMenuButton<StoreConfig>(
            icon: const Icon(Icons.store),
            tooltip: 'Chọn mẫu cửa hàng (White-Label)',
            onSelected: (selected) {
              setState(() => _selectedCategoryId = null);
              ref.read(activeStoreConfigProvider.notifier).switchStore(selected);
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: StoreConfig.sweetStore,
                child: Text('Tiệm Bánh Kẹo (Sweet Store)'),
              ),
              PopupMenuItem(
                value: StoreConfig.coffeeShop,
                child: Text('Quán Cà Phê (Aura Coffee)'),
              ),
              PopupMenuItem(
                value: StoreConfig.fashionStore,
                child: Text('Shop Thời Trang (Urban Style)'),
              ),
            ],
          ),
          // Admin panel navigation for Mobile & Web
          IconButton(
            icon: const Icon(Icons.admin_panel_settings_outlined),
            tooltip: 'Quản trị Admin',
            onPressed: () {
              final isAuthed = !SupabaseConfig.isConfigured ||
                  ref.read(merchantAuthProvider).isAuthenticated;
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => isAuthed
                      ? const AdminDashboardScreen()
                      : const MerchantLoginScreen(popOnSuccess: true),
                ),
              );
            },
          ),
          // Shopping cart preview
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart_outlined),
                tooltip: 'Xem giỏ hàng',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CartScreen(),
                    ),
                  );
                },
              ),
              if (cartItems.isNotEmpty)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${cartItems.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            children: [
              // Banner Slogan & Hotline
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primaryContainer
                      .withValues(alpha: 0.3),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            config.slogan,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          Text(
                            'Hotline: ${config.hotline}',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey.shade700),
                          ),
                        ],
                      ),
                    ),
                    Chip(
                      label: Text(
                        config.storeType.name.toUpperCase(),
                        style: const TextStyle(
                            fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),

              // Product Search Bar (debounced 300ms)
              SearchBarWidget(
                onChanged: (q) => setState(() => _searchQuery = q),
              ),

              // Category Selector Chips (hidden while searching)
              if (!isSearching)
                SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: const Text('Tất cả'),
                          selected: _selectedCategoryId == null,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() => _selectedCategoryId = null);
                            }
                          },
                        ),
                      ),
                      ...categories.map(
                        (cat) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(cat.name),
                            selected: _selectedCategoryId == cat.id,
                            onSelected: (selected) {
                              setState(() {
                                _selectedCategoryId = selected ? cat.id : null;
                              });
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Product Grid (Responsive columns: 2 on mobile, 3-4 on tablet/web, 5 on wide monitors)
              Expanded(
                child: filteredProducts.isEmpty
                    ? EmptyState(
                        icon: isSearching
                            ? Icons.search_off
                            : Icons.inventory_2_outlined,
                        title: isSearching
                            ? "Không tìm thấy sản phẩm cho '$_searchQuery'"
                            : 'Chưa có sản phẩm trong danh mục này',
                        subtitle: isSearching
                            ? 'Thử tìm với từ khóa khác.'
                            : 'Vui lòng chọn danh mục khác hoặc quay lại sau.',
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.maxWidth;
                          final int crossAxisCount;
                          final double childAspectRatio;

                          if (width >= 1050) {
                            crossAxisCount = 5;
                            childAspectRatio = 0.78;
                          } else if (width >= 800) {
                            crossAxisCount = 4;
                            childAspectRatio = 0.76;
                          } else if (width >= 560) {
                            crossAxisCount = 3;
                            childAspectRatio = 0.74;
                          } else {
                            crossAxisCount = 2;
                            childAspectRatio = 0.72;
                          }

                          return GridView.builder(
                            padding: const EdgeInsets.all(12),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              childAspectRatio: childAspectRatio,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                            ),
                            itemCount: filteredProducts.length,
                            itemBuilder: (context, index) {
                              final product = filteredProducts[index];
                              return ProductCard(
                                product: product,
                                currencySymbol: config.currencySymbol,
                                searchQuery: _searchQuery,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          ProductDetailScreen(product: product),
                                    ),
                                  );
                                },
                                onAddToCart: () {
                                  ref
                                      .read(cartNotifierProvider.notifier)
                                      .addItem(product);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      duration: const Duration(seconds: 1),
                                      content:
                                          Text('Đã thêm ${product.name} vào giỏ!'),
                                    ),
                                  );
                                },
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

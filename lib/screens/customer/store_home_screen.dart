import 'package:flutter/material.dart';
import '../../config/store_config.dart';
import '../../services/store_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/product_card.dart';
import '../admin/admin_dashboard_screen.dart';
import 'cart_screen.dart';
import 'product_detail_screen.dart';

class StoreHomeScreen extends StatefulWidget {
  final StoreConfig config;
  final StoreService storeService;
  final ValueChanged<StoreConfig> onSwitchStore;

  const StoreHomeScreen({
    super.key,
    required this.config,
    required this.storeService,
    required this.onSwitchStore,
  });

  @override
  State<StoreHomeScreen> createState() => _StoreHomeScreenState();
}

class _StoreHomeScreenState extends State<StoreHomeScreen> {
  String? _selectedCategoryId;

  @override
  Widget build(BuildContext context) {
    final categories = widget.storeService.categories;
    final allProducts = widget.storeService.products;
    final filteredProducts = _selectedCategoryId == null
        ? allProducts
        : allProducts.where((p) => p.categoryId == _selectedCategoryId).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.config.storeName),
        actions: [
          // White-label store preset switcher
          PopupMenuButton<StoreConfig>(
            icon: const Icon(Icons.store),
            tooltip: 'Chọn mẫu cửa hàng (White-Label)',
            onSelected: (config) {
              setState(() => _selectedCategoryId = null);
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
          // Admin panel navigation for Mobile & Web
          IconButton(
            icon: const Icon(Icons.admin_panel_settings_outlined),
            tooltip: 'Quản trị Admin',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AdminDashboardScreen(
                    config: widget.config,
                    storeService: widget.storeService,
                    onSwitchStore: widget.onSwitchStore,
                  ),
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
                      builder: (context) => CartScreen(
                        config: widget.config,
                        storeService: widget.storeService,
                      ),
                    ),
                  ).then((_) => setState(() {}));
                },
              ),
              if (widget.storeService.cart.isNotEmpty)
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
                      '${widget.storeService.cart.length}',
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Banner Slogan & Hotline
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.config.slogan,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      Text(
                        'Hotline: ${widget.config.hotline}',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),
                Chip(
                  label: Text(
                    widget.config.storeType.name.toUpperCase(),
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),

          // Category Selector Chips
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('Tất cả'),
                    selected: _selectedCategoryId == null,
                    onSelected: (selected) {
                      if (selected) setState(() => _selectedCategoryId = null);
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

          // Product Grid
          Expanded(
            child: filteredProducts.isEmpty
                ? const EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'Chưa có sản phẩm trong danh mục này',
                    subtitle: 'Vui lòng chọn danh mục khác hoặc quay lại sau.',
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.72,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: filteredProducts.length,
                    itemBuilder: (context, index) {
                      final product = filteredProducts[index];
                      return ProductCard(
                        product: product,
                        currencySymbol: widget.config.currencySymbol,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ProductDetailScreen(
                                product: product,
                                config: widget.config,
                                storeService: widget.storeService,
                              ),
                            ),
                          ).then((_) => setState(() {}));
                        },
                        onAddToCart: () {
                          setState(() {
                            widget.storeService.addToCart(product);
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              duration: const Duration(seconds: 1),
                              content: Text('Đã thêm ${product.name} vào giỏ!'),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

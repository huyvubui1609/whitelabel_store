import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/store_config.dart';
import '../../config/supabase_config.dart';
import '../../models/category.dart';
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
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: config.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                switch (config.storeType) {
                  StoreType.bakery => Icons.bakery_dining_rounded,
                  StoreType.coffee => Icons.coffee_rounded,
                  StoreType.fashion => Icons.checkroom_rounded,
                  StoreType.grocery || StoreType.custom => Icons.eco_rounded,
                },
                size: 20,
                color: config.primaryColor,
              ),
            ),
            const SizedBox(width: 10),
            Text(config.storeName),
          ],
        ),
        actions: [
          // White-label store preset switcher popup (quick access)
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
              PopupMenuItem(
                value: StoreConfig.groceryStore,
                child: Text('Siêu Thị Thực Phẩm (Fresh Organics)'),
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
          // Shopping cart preview with badge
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
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                    decoration: BoxDecoration(
                      color: config.primaryColor,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Center(
                      child: Text(
                        '${cartItems.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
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
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final int crossAxisCount;
              final double childAspectRatio;

              if (width >= 1050) {
                crossAxisCount = 4;
                childAspectRatio = 0.74;
              } else if (width >= 750) {
                crossAxisCount = 3;
                childAspectRatio = 0.72;
              } else if (width >= 500) {
                crossAxisCount = 2;
                childAspectRatio = 0.70;
              } else {
                crossAxisCount = 2;
                childAspectRatio = 0.67;
              }

              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // 1. Prominent White-Label Store Switcher Dock
                  SliverToBoxAdapter(
                    child: _buildStoreSwitcher(context, ref, config),
                  ),

                  // 2. Editorial Hero Showcase (Atmospheric banner with high contrast)
                  if (!isSearching)
                    SliverToBoxAdapter(
                      child: _buildHeroBanner(context, config),
                    ),

                  // 3. Search Bar
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: SearchBarWidget(
                        onChanged: (q) => setState(() => _searchQuery = q),
                      ),
                    ),
                  ),

                  // 4. Category Selector Chips (hidden while searching)
                  if (!isSearching)
                    SliverToBoxAdapter(
                      child: _buildCategoryRail(context, config, categories),
                    ),

                  // 5. Catalog Section Header
                  SliverToBoxAdapter(
                    child: _buildCatalogHeader(
                      context,
                      config,
                      categories,
                      filteredProducts.length,
                      isSearching,
                    ),
                  ),

                  // 6. Responsive Product Grid or Empty State
                  if (filteredProducts.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState(
                        icon: isSearching
                            ? Icons.search_off_rounded
                            : Icons.inventory_2_outlined,
                        title: isSearching
                            ? "Không tìm thấy sản phẩm cho '$_searchQuery'"
                            : 'Chưa có sản phẩm trong danh mục này',
                        subtitle: isSearching
                            ? 'Thử tìm với từ khóa khác.'
                            : 'Vui lòng chọn danh mục khác hoặc quay lại sau.',
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                      sliver: SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          childAspectRatio: childAspectRatio,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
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
                                final messenger = ScaffoldMessenger.of(context);
                                messenger.hideCurrentSnackBar();
                                messenger.showSnackBar(
                                  SnackBar(
                                    duration: const Duration(seconds: 3),
                                    behavior: SnackBarBehavior.floating,
                                    content:
                                        Text('Đã thêm ${product.name} vào giỏ!'),
                                    action: SnackBarAction(
                                      label: 'Xem giỏ',
                                      textColor: Theme.of(context)
                                          .colorScheme
                                          .inversePrimary,
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                const CartScreen(),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                          childCount: filteredProducts.length,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// 1-Click White-Label Persona Switcher Bar
  Widget _buildStoreSwitcher(
    BuildContext context,
    WidgetRef ref,
    StoreConfig currentConfig,
  ) {
    final presets = [
      (StoreConfig.sweetStore, '🥐 Tiệm Bánh'),
      (StoreConfig.coffeeShop, '☕ Quán Cà Phê'),
      (StoreConfig.fashionStore, '👗 Thời Trang'),
      (StoreConfig.groceryStore, '🥑 Nông Sản Sạch'),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.6),
            width: 1,
          ),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.palette_outlined,
                  size: 15,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  'MẪU STORE:',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            for (final (preset, label) in presets) ...[
              Builder(
                builder: (context) {
                  final isSelected = currentConfig.storeType == preset.storeType;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      onTap: () {
                        if (!isSelected) {
                          setState(() => _selectedCategoryId = null);
                          ref
                              .read(activeStoreConfigProvider.notifier)
                              .switchStore(preset);
                        }
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? currentConfig.primaryColor
                              : Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest
                                  .withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? currentConfig.primaryColor
                                : Theme.of(context).colorScheme.outlineVariant,
                            width: isSelected ? 1.5 : 1,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: currentConfig.primaryColor
                                        .withValues(alpha: 0.25),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : null,
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Atmospheric Editorial Hero Showcase
  Widget _buildHeroBanner(BuildContext context, StoreConfig config) {
    final (tag, subtitle, perks) = switch (config.storeType) {
      StoreType.bakery => (
        '✦ TIỆM BÁNH NGHỆ NHÂN CHUẨN PHÁP',
        'Bánh nướng tươi mỗi sáng từ bơ Pháp cao cấp • 100% tự nhiên • Giòn xốp chuẩn vị Paris.',
        const [
          (Icons.bakery_dining_outlined, 'Nướng mới mỗi ngày'),
          (Icons.bolt_rounded, 'Giao nhanh 30 phút'),
          (Icons.qr_code_2_rounded, 'VietQR Napas247'),
        ],
      ),
      StoreType.coffee => (
        '✦ SPECIALTY ROASTERY & COFFEE BAR',
        'Hạt Arabica & Robusta Cầu Đất rang mộc thơm lừng • Pha chế thủ công đậm đà từng giọt.',
        const [
          (Icons.coffee_outlined, 'Rang mộc nguyên chất'),
          (Icons.bolt_rounded, 'Giữ nhiệt giao tận nơi'),
          (Icons.qr_code_2_rounded, 'VietQR Napas247'),
        ],
      ),
      StoreType.fashion => (
        '✦ URBAN ATELIER & BOUTIQUE 2026',
        'Bộ sưu tập tối giản, phom dáng chuẩn mực • Vải tự nhiên cao cấp thoáng mát bền đẹp.',
        const [
          (Icons.checkroom_outlined, 'Thiết kế giới hạn'),
          (Icons.sync_alt_rounded, 'Đổi size trong 7 ngày'),
          (Icons.qr_code_2_rounded, 'VietQR Napas247'),
        ],
      ),
      StoreType.grocery || StoreType.custom => (
        '✦ 100% NÔNG SẢN HỮU CƠ TƯƠI SẠCH',
        'Rau củ quả chuẩn VietGAP thu hoạch tại vườn sáng sớm • Giữ trọn độ tươi ngon nguyên bản.',
        const [
          (Icons.eco_outlined, 'Thu hoạch trong ngày'),
          (Icons.verified_outlined, 'Chuẩn sạch VietGAP'),
          (Icons.qr_code_2_rounded, 'VietQR Napas247'),
        ],
      ),
    };

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            config.primaryColor.withValues(alpha: 0.08),
            config.secondaryColor.withValues(alpha: 0.12),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: config.primaryColor.withValues(alpha: 0.22),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: config.primaryColor.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: config.primaryColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  tag,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: config.primaryColor,
                  ),
                ),
              ),
              Row(
                children: [
                  Icon(
                    Icons.phone_in_talk_rounded,
                    size: 14,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    config.hotline,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            config.slogan,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
              letterSpacing: -0.5,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final (icon, text) in perks)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 14, color: config.primaryColor),
                      const SizedBox(width: 5),
                      Text(
                        text,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Modern Tactile Category Pill Rail
  Widget _buildCategoryRail(
    BuildContext context,
    StoreConfig config,
    List<Category> categories,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 4),
      child: SizedBox(
        height: 44,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: const Text('Tất cả'),
                selected: _selectedCategoryId == null,
                showCheckmark: false,
                selectedColor: config.primaryColor,
                backgroundColor: Theme.of(context).colorScheme.surface,
                side: BorderSide(
                  color: _selectedCategoryId == null
                      ? config.primaryColor
                      : Theme.of(context).colorScheme.outlineVariant,
                  width: 1,
                ),
                labelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: _selectedCategoryId == null
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: _selectedCategoryId == null
                      ? Colors.white
                      : Theme.of(context).colorScheme.onSurface,
                ),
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
                  showCheckmark: false,
                  selectedColor: config.primaryColor,
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  side: BorderSide(
                    color: _selectedCategoryId == cat.id
                        ? config.primaryColor
                        : Theme.of(context).colorScheme.outlineVariant,
                    width: 1,
                  ),
                  labelStyle: TextStyle(
                    fontSize: 13,
                    fontWeight: _selectedCategoryId == cat.id
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: _selectedCategoryId == cat.id
                        ? Colors.white
                        : Theme.of(context).colorScheme.onSurface,
                  ),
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
    );
  }

  /// Catalog Header with Category Title and Item Count
  Widget _buildCatalogHeader(
    BuildContext context,
    StoreConfig config,
    List<Category> categories,
    int productCount,
    bool isSearching,
  ) {
    final title = isSearching
        ? "Kết quả tìm kiếm cho '$_searchQuery'"
        : (_selectedCategoryId == null
            ? 'Tất cả sản phẩm'
            : categories
                .firstWhere(
                  (c) => c.id == _selectedCategoryId,
                  orElse: () => categories.first,
                )
                .name);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.onSurface,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$productCount',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          if (_selectedCategoryId != null && !isSearching)
            TextButton(
              onPressed: () => setState(() => _selectedCategoryId = null),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Xem tất cả',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: config.primaryColor,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../models/product.dart';

/// Reusable product card for White-Label storefront catalogs.
class ProductCard extends StatelessWidget {
  final Product product;
  final String currencySymbol;
  final VoidCallback onAddToCart;
  final VoidCallback? onTap;
  final String? searchQuery;

  const ProductCard({
    super.key,
    required this.product,
    required this.currencySymbol,
    required this.onAddToCart,
    this.onTap,
    this.searchQuery,
  });

  static String formatCurrency(double amount) {
    final str = amount.round().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write(',');
      buffer.write(str[i]);
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final primaryColor = colorScheme.primary;

    return Semantics(
      label:
          '${product.name}, ${formatCurrency(product.price)} $currencySymbol${product.isOutOfStock ? ", Hết hàng" : product.isLowStock ? ", Còn ${product.stockQuantity} sản phẩm" : ""}',
      button: true,
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.8),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      color: const Color(0xFFF1F5F9),
                      width: double.infinity,
                      child: CachedNetworkImage(
                        imageUrl: product.imageUrl,
                        fit: BoxFit.cover,
                        placeholder: (ctx, url) => Container(
                          color: const Color(0xFFF1F5F9),
                        ),
                        errorWidget: (ctx, url, err) => Container(
                          color: const Color(0xFFF1F5F9),
                          child: const Center(
                            child: Icon(Icons.inventory_2_outlined,
                                size: 32, color: Color(0xFF94A3B8)),
                          ),
                        ),
                      ),
                    ),
                    if (product.isOutOfStock)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Semantics(
                          liveRegion: true,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A).withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Hết hàng',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                        ),
                      )
                    else if (product.isLowStock)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Semantics(
                          liveRegion: true,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD97706),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Còn ${product.stockQuantity}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHighlightedName(context),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${formatCurrency(product.price)} $currencySymbol',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: colorScheme.onSurface,
                            fontSize: 16,
                            letterSpacing: -0.4,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      // 44x44px ergonomic touch target with high-contrast tactile action
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          tooltip: product.isOutOfStock
                              ? 'Tạm hết hàng'
                              : 'Thêm vào giỏ',
                          onPressed: product.isOutOfStock ? null : onAddToCart,
                          icon: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: product.isOutOfStock
                                  ? colorScheme.surfaceContainerHighest
                                  : primaryColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              product.isOutOfStock
                                  ? Icons.block
                                  : Icons.add_shopping_cart_rounded,
                              size: 17,
                              color: product.isOutOfStock
                                  ? colorScheme.onSurfaceVariant
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildHighlightedName(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final baseStyle = TextStyle(
      fontWeight: FontWeight.w700,
      fontSize: 14,
      color: colorScheme.onSurface,
      height: 1.25,
      letterSpacing: -0.1,
    );
    final query = searchQuery?.trim() ?? '';
    if (query.isEmpty) {
      return Text(
        product.name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: baseStyle,
      );
    }

    final lowerName = product.name.toLowerCase();
    final lowerQuery = query.toLowerCase();
    final matchIndex = lowerName.indexOf(lowerQuery);
    if (matchIndex < 0) {
      return Text(
        product.name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: baseStyle,
      );
    }

    final before = product.name.substring(0, matchIndex);
    final match =
        product.name.substring(matchIndex, matchIndex + query.length);
    final after = product.name.substring(matchIndex + query.length);
    final highlightColor = Theme.of(context).colorScheme.primary;

    return RichText(
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: baseStyle,
        children: [
          if (before.isNotEmpty) TextSpan(text: before),
          TextSpan(
            text: match,
            style: baseStyle.copyWith(
              fontWeight: FontWeight.w800,
              color: highlightColor,
            ),
          ),
          if (after.isNotEmpty) TextSpan(text: after),
        ],
      ),
    );
  }
}

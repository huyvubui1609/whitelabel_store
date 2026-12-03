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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final primaryColor = colorScheme.primary;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                color: colorScheme.surfaceContainerHighest,
                width: double.infinity,
                child: CachedNetworkImage(
                  imageUrl: product.imageUrl,
                  fit: BoxFit.cover,
                  placeholder: (ctx, url) => const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                  errorWidget: (ctx, url, err) => Container(
                    color: colorScheme.surfaceContainerHighest,
                    child: const Center(
                      child: Icon(Icons.broken_image,
                          size: 40, color: Colors.grey),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10.0),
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
                          '${product.price.toStringAsFixed(0)} $currencySymbol',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: primaryColor,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      // 44x44px minimum touch target for ergonomic tap
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          tooltip: 'Thêm vào giỏ',
                          onPressed: onAddToCart,
                          icon: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: primaryColor,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.add,
                                size: 16, color: Colors.white),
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
    );
  }

  Widget _buildHighlightedName(BuildContext context) {
    final baseStyle = DefaultTextStyle.of(context).style.copyWith(
          fontWeight: FontWeight.w500,
          fontSize: 13,
        );
    final query = searchQuery?.trim() ?? '';
    if (query.isEmpty) {
      return Text(
        product.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: baseStyle.copyWith(fontWeight: FontWeight.bold),
      );
    }

    final lowerName = product.name.toLowerCase();
    final lowerQuery = query.toLowerCase();
    final matchIndex = lowerName.indexOf(lowerQuery);
    if (matchIndex < 0) {
      return Text(
        product.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: baseStyle.copyWith(fontWeight: FontWeight.bold),
      );
    }

    final before = product.name.substring(0, matchIndex);
    final match =
        product.name.substring(matchIndex, matchIndex + query.length);
    final after = product.name.substring(matchIndex + query.length);
    final highlightColor = Theme.of(context).colorScheme.primary;

    return RichText(
      maxLines: 1,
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

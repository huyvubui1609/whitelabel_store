import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/store_config.dart';

/// Interactive, white-label VietQR Card compliant with Napas 247 standard.
class VietQrCard extends StatelessWidget {
  final StoreConfig config;
  final double amount;
  final String orderCode;
  final bool compact;

  const VietQrCard({
    super.key,
    required this.config,
    required this.amount,
    required this.orderCode,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currency = config.currencySymbol;

    // Fallback: If store bank config is incomplete, show manual transfer guide
    if (!config.hasBankConfig) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.amber.shade50,
          border: Border.all(color: Colors.amber.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info_outline, color: Colors.amber.shade900, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Hướng dẫn chuyển khoản thủ công',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.amber.shade900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Cửa hàng: ${config.storeName}'),
            if (config.bankName.isNotEmpty) Text('Ngân hàng: ${config.bankName}'),
            if (config.bankAccountNumber.isNotEmpty)
              Text('Số tài khoản: ${config.bankAccountNumber}'),
            Text('Chủ tài khoản: ${config.bankAccountHolder}'),
            Text('Số tiền: ${amount.toStringAsFixed(0)} $currency'),
            Text('Nội dung chuyển khoản: $orderCode'),
          ],
        ),
      );
    }

    final qrUrl = config.buildVietQrUrl(amount: amount, orderCode: orderCode);
    final cleanAccountNumber = config.bankAccountNumber.replaceAll(' ', '').trim();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant.withAlpha(120), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header with Napas 247 & VietQR Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: colorScheme.primary.withAlpha(20),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.verified_user_outlined, size: 18, color: colorScheme.primary),
                    const SizedBox(width: 6),
                    Text(
                      'NAPAS 247 • VIETQR CHUẨN',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.green.shade600,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'TỰ ĐỘNG',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // QR Code Image Container
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(
                      imageUrl: qrUrl,
                      height: compact ? 180 : 230,
                      fit: BoxFit.contain,
                      placeholder: (context, url) => SizedBox(
                        height: compact ? 180 : 230,
                        child: const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                      errorWidget: (context, url, error) => SizedBox(
                        height: compact ? 180 : 230,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.qr_code_2, size: 54, color: Colors.grey.shade400),
                              const SizedBox(height: 6),
                              Text(
                                'Không tải được mã QR trực tuyến',
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Bank Account Info Table
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      _buildInfoRow(
                        context: context,
                        label: 'Ngân hàng',
                        value: '${config.bankName} (${config.bankCode})',
                      ),
                      const Divider(height: 12),
                      _buildInfoRow(
                        context: context,
                        label: 'Số tài khoản',
                        value: config.bankAccountNumber,
                        copyText: cleanAccountNumber,
                        isHighlight: true,
                      ),
                      const Divider(height: 12),
                      _buildInfoRow(
                        context: context,
                        label: 'Chủ tài khoản',
                        value: config.bankAccountHolder,
                      ),
                      const Divider(height: 12),
                      _buildInfoRow(
                        context: context,
                        label: 'Số tiền',
                        value: '${amount.toStringAsFixed(0)} $currency',
                        copyText: amount.round().toString(),
                        isHighlight: true,
                        highlightColor: colorScheme.primary,
                      ),
                      const Divider(height: 12),
                      _buildInfoRow(
                        context: context,
                        label: 'Nội dung CK',
                        value: orderCode,
                        copyText: orderCode,
                        isHighlight: true,
                        highlightColor: Colors.deepOrange.shade700,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Action Buttons: Copy STK & Copy Nội dung
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: OutlinedButton.icon(
                          onPressed: () => _copyToClipboard(
                            context,
                            cleanAccountNumber,
                            'Đã sao chép số tài khoản: $cleanAccountNumber',
                          ),
                          icon: const Icon(Icons.copy, size: 16),
                          label: const Text(
                            'Chép STK',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: OutlinedButton.icon(
                          onPressed: () => _copyToClipboard(
                            context,
                            orderCode,
                            'Đã sao chép nội dung: $orderCode',
                          ),
                          icon: const Icon(Icons.content_copy, size: 16),
                          label: const Text(
                            'Chép Nội dung',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Open Banking App Button
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      _copyToClipboard(
                        context,
                        cleanAccountNumber,
                        'Đã sao chép số tài khoản $cleanAccountNumber. Hãy mở ứng dụng ngân hàng của bạn!',
                      );
                    },
                    icon: const Icon(Icons.account_balance, size: 18),
                    label: const Text(
                      'Mở App Ngân Hàng',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _copyToClipboard(BuildContext context, String text, String message) {
    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildInfoRow({
    required BuildContext context,
    required String label,
    required String value,
    String? copyText,
    bool isHighlight = false,
    Color? highlightColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isHighlight ? FontWeight.bold : FontWeight.w500,
                    color: highlightColor ?? (isHighlight ? Colors.black87 : Colors.grey.shade900),
                  ),
                ),
              ),
              if (copyText != null) ...[
                const SizedBox(width: 4),
                SizedBox(
                  width: 24,
                  height: 24,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.copy, size: 14),
                    tooltip: 'Sao chép',
                    onPressed: () => _copyToClipboard(
                      context,
                      copyText,
                      'Đã sao chép: $copyText',
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

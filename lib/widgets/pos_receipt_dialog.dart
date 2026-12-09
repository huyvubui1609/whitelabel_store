import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/store_config.dart';
import '../models/order.dart';
import '../utils/print_helper.dart';

enum ReceiptPaperSize {
  k80(340, 'Khổ 80mm (K80)'),
  k58(250, 'Khổ 58mm (K58)');

  final double width;
  final String label;
  const ReceiptPaperSize(this.width, this.label);
}

/// Dialog presenting an authentic POS thermal receipt for customer orders,
/// supporting standard 80mm and 58mm roll widths, instant printing, and text export.
class PosReceiptDialog extends StatefulWidget {
  final Order order;

  const PosReceiptDialog({
    super.key,
    required this.order,
  });

  @override
  State<PosReceiptDialog> createState() => _PosReceiptDialogState();
}

class _PosReceiptDialogState extends State<PosReceiptDialog> {
  ReceiptPaperSize _paperSize = ReceiptPaperSize.k80;

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$d/$m/$y $h:$min';
  }

  String _buildReceiptPlainText(StoreConfig store) {
    final buf = StringBuffer();
    final sep = _paperSize == ReceiptPaperSize.k80
        ? '========================================\n'
        : '-----------------------------\n';

    buf.writeln(store.storeName.toUpperCase());
    buf.writeln(store.slogan);
    buf.writeln('Đ/C: ${store.address}');
    buf.writeln('Hotline: ${store.hotline}');
    buf.write(sep);
    buf.writeln('HÓA ĐƠN BÁN LẺ & GIAO HÀNG');
    buf.writeln('Mã đơn: ${widget.order.displayCode}');
    buf.writeln('Thời gian: ${_formatDateTime(widget.order.createdAt)}');
    buf.writeln('Khách hàng: ${widget.order.customerName}');
    buf.writeln('SĐT: ${widget.order.customerPhone}');
    buf.writeln('Địa chỉ: ${widget.order.deliveryAddress}');
    buf.write(sep);
    buf.writeln('DANH SÁCH MÓN:');

    for (final item in widget.order.items) {
      final subtotal = item.totalPrice;
      buf.writeln('- ${item.product.name}');
      buf.writeln(
        '  ${item.quantity} x ${item.product.price.toStringAsFixed(0)} = ${subtotal.toStringAsFixed(0)} ${store.currencySymbol}',
      );
    }

    buf.write(sep);
    buf.writeln(
      'TỔNG CỘNG: ${widget.order.totalAmount.toStringAsFixed(0)} ${store.currencySymbol}',
    );
    buf.writeln(
      'Hình thức TT: ${widget.order.paymentMethod == 'bank_transfer' ? 'Chuyển khoản (VietQR)' : 'Tiền mặt (COD)'}',
    );

    if (store.hasBankConfig) {
      buf.write(sep);
      buf.writeln('THÔNG TIN CHUYỂN KHOẢN:');
      buf.writeln('Ngân hàng: ${store.bankCode}');
      buf.writeln('Số TK: ${store.bankAccountNumber}');
      buf.writeln('Chủ TK: ${store.bankAccountHolder}');
      buf.writeln('Nội dung: ${widget.order.displayCode}');
    }

    buf.write(sep);
    buf.writeln('CẢM ƠN QUÝ KHÁCH & HẸN GẶP LẠI!');
    return buf.toString();
  }

  void _copyReceiptText(StoreConfig store) {
    final text = _buildReceiptPlainText(store);
    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã sao chép nội dung hóa đơn POS vào bộ nhớ tạm!'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _handlePrint(StoreConfig store) {
    triggerPrint();
    if (!kIsWeb) {
      // shortcut: On desktop platforms without native thermal drivers, copy formatted text to clipboard, upgrade to cups/esc_pos printer driver when hardware is available
      _copyReceiptText(store);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreConfig.active;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 520,
          maxHeight: 720,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A000000),
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top control bar
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.receipt_long, color: Colors.blueGrey),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Phiếu in nhiệt POS',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Paper size selector
                    SegmentedButton<ReceiptPaperSize>(
                      segments: const [
                        ButtonSegment(
                          value: ReceiptPaperSize.k80,
                          label: Text('80mm'),
                        ),
                        ButtonSegment(
                          value: ReceiptPaperSize.k58,
                          label: Text('58mm'),
                        ),
                      ],
                      selected: {_paperSize},
                      onSelectionChanged: (selected) {
                        if (selected.isNotEmpty) {
                          setState(() => _paperSize = selected.first);
                        }
                      },
                      style: SegmentedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                      icon: const Icon(Icons.close),
                      tooltip: 'Đóng',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),

              // Scrollable receipt container (Paper look)
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  child: Center(
                    child: Container(
                      width: _paperSize.width,
                      padding: EdgeInsets.symmetric(
                        horizontal: _paperSize == ReceiptPaperSize.k80 ? 16 : 12,
                        vertical: 18,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0F000000),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: DefaultTextStyle(
                        style: const TextStyle(
                          color: Colors.black87,
                          fontSize: 12,
                          fontFamily: 'monospace',
                          height: 1.35,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Header
                            Text(
                              store.storeName.toUpperCase(),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize:
                                    _paperSize == ReceiptPaperSize.k80 ? 16 : 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              store.slogan,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 11,
                                fontStyle: FontStyle.italic,
                                color: Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Đ/C: ${store.address}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 10),
                            ),
                            Text(
                              'Hotline: ${store.hotline}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _buildDashedLine(),
                            const SizedBox(height: 8),

                            // Receipt Title & Order metadata
                            const Text(
                              'PHIẾU GIAO HÀNG',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _buildInfoRow('Mã đơn:', widget.order.displayCode),
                            _buildInfoRow(
                              'Ngày đặt:',
                              _formatDateTime(widget.order.createdAt),
                            ),
                            _buildInfoRow(
                              'Khách hàng:',
                              widget.order.customerName,
                            ),
                            _buildInfoRow('SĐT:', widget.order.customerPhone),
                            _buildInfoRow(
                              'Địa chỉ:',
                              widget.order.deliveryAddress,
                            ),
                            const SizedBox(height: 8),
                            _buildDashedLine(),
                            const SizedBox(height: 8),

                            // Items Table Header
                            Row(
                              children: [
                                const Expanded(
                                  flex: 5,
                                  child: Text(
                                    'Món',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const Expanded(
                                  flex: 2,
                                  child: Text(
                                    'SL',
                                    textAlign: TextAlign.center,
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    'T.Tiền',
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            _buildDashedLine(),
                            const SizedBox(height: 6),

                            // Items List
                            ...widget.order.items.map((item) {
                              final subtotal = item.totalPrice;
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 3),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.product.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        Text(
                                          '${item.quantity} x ${item.product.price.toStringAsFixed(0)}',
                                          style: const TextStyle(
                                            color: Colors.black54,
                                            fontSize: 11,
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          '${subtotal.toStringAsFixed(0)} ${store.currencySymbol}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }),

                            const SizedBox(height: 8),
                            _buildDashedLine(),
                            const SizedBox(height: 8),

                            // Summary
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'TỔNG CỘNG:',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    '${widget.order.totalAmount.toStringAsFixed(0)} ${store.currencySymbol}',
                                    textAlign: TextAlign.right,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Thanh toán:',
                                  style: TextStyle(fontSize: 11),
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    widget.order.paymentMethod == 'bank_transfer'
                                        ? 'Chuyển khoản (VietQR)'
                                        : 'Tiền mặt (COD)',
                                    textAlign: TextAlign.right,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            // Mini VietQR for Bank Transfer scanning
                            if (store.hasBankConfig) ...[
                              const SizedBox(height: 10),
                              _buildDashedLine(),
                              const SizedBox(height: 10),
                              Center(
                                child: Column(
                                  children: [
                                    const Text(
                                      'QUÉT MÃ ĐỂ THANH TOÁN',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: Colors.grey.shade400,
                                        ),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: CachedNetworkImage(
                                        imageUrl: store.buildVietQrUrl(
                                          amount: widget.order.totalAmount,
                                          orderCode: widget.order.displayCode,
                                        ),
                                        width: _paperSize == ReceiptPaperSize.k80
                                            ? 130
                                            : 110,
                                        height: _paperSize == ReceiptPaperSize.k80
                                            ? 130
                                            : 110,
                                        fit: BoxFit.contain,
                                        placeholder: (ctx, url) => const SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: Center(
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          ),
                                        ),
                                        errorWidget: (ctx, url, err) =>
                                            const Icon(
                                          Icons.qr_code,
                                          size: 40,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'STK: ${store.bankAccountNumber} (${store.bankCode})',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      'Chủ TK: ${store.bankAccountHolder}',
                                      style: const TextStyle(
                                        fontSize: 9,
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            const SizedBox(height: 10),
                            _buildDashedLine(),
                            const SizedBox(height: 10),

                            // Footer message
                            const Text(
                              'CẢM ƠN QUÝ KHÁCH & HẸN GẶP LẠI!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Bottom Action Buttons
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
                child: Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _copyReceiptText(store),
                      icon: const Icon(Icons.copy, size: 18),
                      label: const Text('Sao chép phiếu'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(120, 44),
                      ),
                    ),
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: () => _handlePrint(store),
                      icon: const Icon(Icons.print, size: 18),
                      label: const Text('In hóa đơn'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            Theme.of(context).colorScheme.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(130, 44),
                      ),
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

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 11,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.black,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashedLine() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final dashCount = (constraints.constrainWidth() / 8).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            dashCount,
            (_) => Container(
              width: 4,
              height: 1,
              color: Colors.black38,
            ),
          ),
        );
      },
    );
  }
}

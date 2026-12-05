import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whitelabel_store/config/store_config.dart';
import 'package:whitelabel_store/models/order.dart';
import 'package:whitelabel_store/models/product.dart';
import 'package:whitelabel_store/widgets/pos_receipt_dialog.dart';

void main() {
  group('PosReceiptDialog Widget Tests', () {
    final sampleOrder = Order(
      id: 'ord_12345678',
      customerName: 'Trần Thị Mai',
      customerPhone: '0987654321',
      deliveryAddress: '456 Phố Huế, Hà Nội',
      items: [
        CartItem(
          product: const Product(
            id: 'p1',
            name: 'Bánh Croissant Bơ Pháp',
            price: 35000,
            imageUrl: '',
            description: 'Thơm bơ',
            categoryId: 'c1',
          ),
          quantity: 2,
        ),
      ],
      totalAmount: 70000,
      createdAt: DateTime(2026, 12, 5, 14, 30),
      orderCode: 'ORD-123456',
      paymentMethod: 'bank_transfer',
    );

    testWidgets('renders complete POS receipt information and branding',
        (tester) async {
      StoreConfig.active = const StoreConfig(
        storeName: 'Sweet Bakery POS',
        slogan: 'Hương vị tuyệt hảo',
        hotline: '1900 8899',
        address: '100 Lê Lợi',
        bankCode: 'VCB',
        bankAccountNumber: '0988112233',
        bankAccountHolder: 'SWEET BAKERY',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PosReceiptDialog(order: sampleOrder),
          ),
        ),
      );

      // Verify header and store branding
      expect(find.text('SWEET BAKERY POS'), findsOneWidget);
      expect(find.text('Hương vị tuyệt hảo'), findsOneWidget);
      expect(find.text('Hotline: 1900 8899'), findsOneWidget);

      // Verify order metadata
      expect(find.text('ORD-123456'), findsOneWidget);
      expect(find.text('Trần Thị Mai'), findsOneWidget);
      expect(find.text('0987654321'), findsOneWidget);
      expect(find.text('456 Phố Huế, Hà Nội'), findsOneWidget);

      // Verify items and total
      expect(find.text('Bánh Croissant Bơ Pháp'), findsOneWidget);
      expect(find.text('70000 ₫'), findsWidgets);

      // Verify buttons
      expect(find.text('Sao chép phiếu'), findsOneWidget);
      expect(find.text('In hóa đơn'), findsOneWidget);
    });

    testWidgets('switches between 80mm and 58mm paper sizes',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PosReceiptDialog(order: sampleOrder),
          ),
        ),
      );

      expect(find.text('80mm'), findsOneWidget);
      expect(find.text('58mm'), findsOneWidget);

      // Tap 58mm
      await tester.tap(find.text('58mm'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 100));

      // Tap 80mm back
      await tester.tap(find.text('80mm'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 100));
    });
  });
}

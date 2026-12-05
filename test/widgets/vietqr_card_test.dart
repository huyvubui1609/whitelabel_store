import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whitelabel_store/config/store_config.dart';
import 'package:whitelabel_store/widgets/vietqr_card.dart';

void main() {
  group('VietQrCard Widget Tests', () {
    testWidgets('renders bank details and order code when bank info is configured',
        (tester) async {
      const config = StoreConfig(
        storeName: 'Bakery Store',
        slogan: 'Fresh Bakes',
        bankCode: 'VCB',
        bankAccountNumber: '0123456789',
        bankAccountHolder: 'BAKERY STORE LTD',
      );
      StoreConfig.active = config;

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: VietQrCard(
                amount: 150000,
                orderCode: 'ORD-TEST01',
                config: config,
              ),
            ),
          ),
        ),
      );

      expect(find.text('NAPAS 247 • VIETQR CHUẨN'), findsOneWidget);
      expect(find.text('0123456789'), findsOneWidget);
      expect(find.text('BAKERY STORE LTD'), findsOneWidget);
      expect(find.text('ORD-TEST01'), findsWidgets);
      expect(find.text('150000 ₫'), findsOneWidget);
      expect(find.text('Chép STK'), findsOneWidget);
      expect(find.text('Chép Nội dung'), findsOneWidget);
    });

    testWidgets('displays fallback guide when bank config is not available',
        (tester) async {
      const config = StoreConfig(
        storeName: 'Offline Store',
        slogan: 'No Bank',
        bankCode: '',
        bankAccountNumber: '',
      );
      StoreConfig.active = config;

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: VietQrCard(
              amount: 50000,
              orderCode: 'ORD-NOBANK',
              config: config,
            ),
          ),
        ),
      );

      expect(
        find.text('Hướng dẫn chuyển khoản thủ công'),
        findsOneWidget,
      );
      expect(
        find.text('Cửa hàng: Offline Store'),
        findsOneWidget,
      );
      expect(
        find.text('Nội dung chuyển khoản: ORD-NOBANK'),
        findsOneWidget,
      );
    });
  });
}

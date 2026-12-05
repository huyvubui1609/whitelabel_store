import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whitelabel_store/config/store_config.dart';

void main() {
  group('StoreConfig.fromMap', () {
    test('correctly parses store data from Supabase row', () {
      final map = {
        'name': 'Cloud Bakery',
        'slogan': 'Bánh tươi mỗi ngày',
        'currency_symbol': '₫',
        'store_type': 'bakery',
        'primary_color_hex': 'FFE11D48',
        'secondary_color_hex': 'FFF59E0B',
        'hotline': '1800 1122',
        'address': '456 Hai Bà Trưng',
        'bank_name': 'Techcombank',
        'bank_account_number': '1903001122',
        'bank_account_name': 'BAKERY LTD',
      };

      final config = StoreConfig.fromMap(map);
      expect(config.storeName, 'Cloud Bakery');
      expect(config.slogan, 'Bánh tươi mỗi ngày');
      expect(config.storeType, StoreType.bakery);
      expect(config.primaryColor, const Color(0xFFE11D48));
      expect(config.secondaryColor, const Color(0xFFF59E0B));
      expect(config.hotline, '1800 1122');
      expect(config.bankName, 'Techcombank');
      expect(config.bankAccountNumber, '1903001122');
      expect(config.bankAccountName, 'BAKERY LTD');
      expect(config.bankAccountHolder, 'BAKERY LTD');
      expect(config.bankCode, 'VCB'); // default if not in map
      expect(config.hasBankConfig, isTrue);
    });

    test('correctly parses bank_code and bank_account_holder from map', () {
      final map = {
        'name': 'Cloud Coffee',
        'bank_code': 'TCB',
        'bank_account_number': '987654321',
        'bank_account_holder': 'AURA COFFEE LTD',
      };

      final config = StoreConfig.fromMap(map);
      expect(config.bankCode, 'TCB');
      expect(config.bankAccountNumber, '987654321');
      expect(config.bankAccountHolder, 'AURA COFFEE LTD');
      expect(config.hasBankConfig, isTrue);
    });

    test('generates valid VietQR Napas 247 URL', () {
      const config = StoreConfig(
        storeName: 'Test Store',
        slogan: 'Test',
        bankCode: 'MB',
        bankAccountNumber: '0987 654 321',
        bankAccountHolder: 'NGUYEN VAN A',
      );

      final url = config.buildVietQrUrl(
        amount: 250000,
        orderCode: 'ORD-123456',
      );

      expect(
        url,
        'https://img.vietqr.io/image/MB-0987654321-compact2.png?amount=250000&addInfo=ORD-123456&accountName=NGUYEN%20VAN%20A',
      );
    });

    test('hasBankConfig returns false when bank credentials are empty', () {
      const config = StoreConfig(
        storeName: 'No Bank Store',
        slogan: 'Test',
        bankCode: '',
        bankAccountNumber: '',
      );

      expect(config.hasBankConfig, isFalse);
    });

    test('falls back gracefully on empty or malformed color hex', () {
      final map = {
        'name': 'Default Store',
        'primary_color_hex': '',
        'secondary_color_hex': 'invalid',
      };

      final config = StoreConfig.fromMap(map);
      expect(config.storeName, 'Default Store');
      expect(config.primaryColor, const Color(0xFFE11D48));
      expect(config.secondaryColor, const Color(0xFFF59E0B));
    });
  });
}

import 'package:flutter/material.dart';

enum StoreType {
  bakery,
  coffee,
  fashion,
  grocery,
  custom,
}

class StoreConfig {
  final String storeName;
  final String slogan;
  final String currencySymbol;
  final StoreType storeType;
  final Color primaryColor;
  final Color secondaryColor;
  final String hotline;
  final String address;
  final String bankCode;
  final String bankName;
  final String bankAccountNumber;
  final String? bankAccountName;
  final String bankAccountHolder;

  static StoreConfig active = StoreConfig.sweetStore;

  const StoreConfig({
    required this.storeName,
    required this.slogan,
    this.currencySymbol = '₫',
    this.storeType = StoreType.bakery,
    this.primaryColor = const Color(0xFFE11D48),
    this.secondaryColor = const Color(0xFFF59E0B),
    this.hotline = '1900 6868',
    this.address = '123 Phố Ẩm Thực, TP. HCM',
    this.bankCode = 'VCB',
    this.bankName = 'Vietcombank (Chi nhánh TP. HCM)',
    this.bankAccountNumber = '0123 456 789',
    this.bankAccountName,
    String? bankAccountHolder,
  }) : bankAccountHolder =
            bankAccountHolder ?? bankAccountName ?? 'SWEET STORE CO LTD';

  bool get hasBankConfig =>
      bankCode.trim().isNotEmpty && bankAccountNumber.trim().isNotEmpty;

  /// Generates dynamic VietQR URL compliant with Napas 247:
  /// `https://img.vietqr.io/image/<BANK_ID>-<ACCOUNT_NO>-compact2.png?amount=<TOTAL>&addInfo=<ORDER_CODE>&accountName=<ACCOUNT_HOLDER>`
  String buildVietQrUrl({
    required double amount,
    required String orderCode,
  }) {
    final cleanAcc = bankAccountNumber.replaceAll(' ', '').trim();
    final cleanAmount = amount.round().toString();
    final encodedInfo = Uri.encodeComponent(orderCode.trim());
    final encodedHolder = Uri.encodeComponent(bankAccountHolder.trim());
    return 'https://img.vietqr.io/image/$bankCode-$cleanAcc-compact2.png?amount=$cleanAmount&addInfo=$encodedInfo&accountName=$encodedHolder';
  }

  ThemeData get themeData => ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFBFBFC),
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          primary: primaryColor,
          secondary: secondaryColor,
          surface: Colors.white,
        ),
        appBarTheme: AppBarTheme(
          centerTitle: true,
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: Colors.black.withAlpha(14),
              width: 1,
            ),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 0,
            minimumSize: const Size(44, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      );

  String get primaryColorHex => primaryColor.toARGB32().toRadixString(16).toUpperCase();

  factory StoreConfig.fromMap(Map<String, dynamic> map) {
    final typeStr = (map['store_type'] as String?) ?? 'bakery';
    final type = StoreType.values.firstWhere(
      (t) => t.name == typeStr,
      orElse: () => StoreType.bakery,
    );
    Color parseHex(String? hex, Color fallback) {
      if (hex == null || hex.isEmpty) return fallback;
      final clean = hex.replaceAll('#', '').replaceAll('0x', '');
      final val = int.tryParse(clean, radix: 16);
      if (val == null) return fallback;
      return Color(clean.length <= 6 ? 0xFF000000 | val : val);
    }
    return StoreConfig(
      storeName: (map['name'] as String?) ?? 'Sweet Store',
      slogan: (map['slogan'] as String?) ?? '',
      currencySymbol: (map['currency_symbol'] as String?) ?? '₫',
      storeType: type,
      primaryColor: parseHex(map['primary_color_hex'] as String?, const Color(0xFFE11D48)),
      secondaryColor: parseHex(map['secondary_color_hex'] as String?, const Color(0xFFF59E0B)),
      hotline: (map['hotline'] as String?) ?? '1900 6868',
      address: (map['address'] as String?) ?? '',
      bankCode: (map['bank_code'] as String?) ?? 'VCB',
      bankName: (map['bank_name'] as String?) ?? 'Vietcombank (CN Bến Thành)',
      bankAccountNumber: (map['bank_account_number'] as String?) ?? '0071 000 888 999',
      bankAccountName: map['bank_account_name'] as String? ?? 'SWEET STORE CO LTD',
      bankAccountHolder: (map['bank_account_holder'] as String?) ??
          (map['bank_account_name'] as String?) ??
          'SWEET STORE CO LTD',
    );
  }

  // Preset 1: Cửa hàng bánh kẹo & đồ ngọt cao cấp (Rose Velvet & Honey Gold)
  static const StoreConfig sweetStore = StoreConfig(
    storeName: 'Sweet Store',
    slogan: 'Hương vị ngọt ngào trong từng món bánh',
    storeType: StoreType.bakery,
    primaryColor: Color(0xFFE11D48),
    secondaryColor: Color(0xFFF59E0B),
    bankCode: 'VCB',
    bankName: 'Vietcombank (CN Bến Thành)',
    bankAccountNumber: '0071 000 888 999',
    bankAccountHolder: 'SWEET STORE CO LTD',
  );

  // Preset 2: Quán Cà phê & Đồ uống (Warm Espresso & Caramel Cream)
  static const StoreConfig coffeeShop = StoreConfig(
    storeName: 'Aura Coffee & Tea',
    slogan: 'Cà phê nguyên chất, kết nối cảm xúc',
    storeType: StoreType.coffee,
    primaryColor: Color(0xFF78350F),
    secondaryColor: Color(0xFFD97706),
    bankCode: 'TCB',
    bankName: 'Techcombank (CN Sài Gòn)',
    bankAccountNumber: '1903 888 666 001',
    bankAccountHolder: 'AURA COFFEE AND TEA',
  );

  // Preset 3: Cửa hàng thời trang & Boutique (Midnight Obsidian & Champagne)
  static const StoreConfig fashionStore = StoreConfig(
    storeName: 'Urban Style Boutique',
    slogan: 'Thời trang thanh lịch & hiện đại',
    storeType: StoreType.fashion,
    primaryColor: Color(0xFF0F172A),
    secondaryColor: Color(0xFFCA8A04),
    bankCode: 'MB',
    bankName: 'MB Bank (CN Hội Sở)',
    bankAccountNumber: '8888 6666 9999',
    bankAccountHolder: 'URBAN STYLE BOUTIQUE',
  );

  // Preset 4: Siêu thị thực phẩm sạch & Hàng tiêu dùng (Emerald & Sunset Tangerine)
  static const StoreConfig groceryStore = StoreConfig(
    storeName: 'Fresh Organics Market',
    slogan: 'Nông sản hữu cơ tươi ngon mỗi ngày',
    storeType: StoreType.grocery,
    primaryColor: Color(0xFF059669),
    secondaryColor: Color(0xFFEA580C),
    bankCode: 'ICB',
    bankName: 'Vietinbank (CN Gia Định)',
    bankAccountNumber: '1088 7766 5544',
    bankAccountHolder: 'FRESH ORGANICS MARKET',
  );
}

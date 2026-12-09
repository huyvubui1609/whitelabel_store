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
  final Color scaffoldColor;
  final Color surfaceColor;

  static StoreConfig active = StoreConfig.sweetStore;

  const StoreConfig({
    required this.storeName,
    required this.slogan,
    this.currencySymbol = '₫',
    this.storeType = StoreType.bakery,
    this.primaryColor = const Color(0xFFE11D48),
    this.secondaryColor = const Color(0xFFF59E0B),
    this.scaffoldColor = const Color(0xFFFFFBF5),
    this.surfaceColor = Colors.white,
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
        brightness: Brightness.light,
        scaffoldBackgroundColor: scaffoldColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          brightness: Brightness.light,
          primary: primaryColor,
          secondary: secondaryColor,
          surface: surfaceColor,
          onSurface: const Color(0xFF0F172A),
          onSurfaceVariant: const Color(0xFF475569),
          outlineVariant: const Color(0xFFE2E8F0),
        ),
        appBarTheme: AppBarTheme(
          centerTitle: false,
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF0F172A),
          elevation: 0,
          scrolledUnderElevation: 1,
          titleTextStyle: const TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
          iconTheme: const IconThemeData(color: Color(0xFF334155)),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(
              color: Color(0xFFE2E8F0),
              width: 1,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: primaryColor, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFEF4444)),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 0,
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            minimumSize: const Size(44, 44),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.1,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            elevation: 0,
            foregroundColor: const Color(0xFF1E293B),
            minimumSize: const Size(44, 44),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            side: const BorderSide(color: Color(0xFFCBD5E1)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: const Color(0xFFF1F5F9),
          disabledColor: const Color(0xFFE2E8F0),
          selectedColor: primaryColor.withValues(alpha: 0.12),
          side: const BorderSide(color: Color(0xFFE2E8F0), width: 0.8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          labelStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Color(0xFF334155),
          ),
        ),
        dividerTheme: const DividerThemeData(
          color: Color(0xFFF1F5F9),
          thickness: 1,
          space: 1,
        ),
      );

  ThemeData get darkThemeData => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          brightness: Brightness.dark,
          primary: primaryColor,
          secondary: secondaryColor,
          surface: const Color(0xFF1E293B),
          outlineVariant: const Color(0xFF334155),
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          backgroundColor: Color(0xFF1E293B),
          foregroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 1,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
          iconTheme: IconThemeData(color: Color(0xFF94A3B8)),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: const Color(0xFF1E293B),
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(
              color: Color(0xFF334155),
              width: 1,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF1E293B),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFF334155)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFF334155)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: primaryColor, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFEF4444)),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 0,
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            minimumSize: const Size(44, 44),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.1,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            elevation: 0,
            foregroundColor: Colors.white,
            minimumSize: const Size(44, 44),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            side: const BorderSide(color: Color(0xFF475569)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: const Color(0xFF1E293B),
          disabledColor: const Color(0xFF334155),
          selectedColor: primaryColor.withValues(alpha: 0.25),
          side: const BorderSide(color: Color(0xFF334155), width: 0.8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          labelStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Color(0xFFE2E8F0),
          ),
        ),
        dividerTheme: const DividerThemeData(
          color: Color(0xFF334155),
          thickness: 1,
          space: 1,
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
    final Color defaultScaffold = switch (type) {
      StoreType.bakery => const Color(0xFFFCF9F5),
      StoreType.coffee => const Color(0xFFFAF6F0),
      StoreType.grocery => const Color(0xFFF2F9F5),
      StoreType.fashion || StoreType.custom => const Color(0xFFF8FAFC),
    };
    return StoreConfig(
      storeName: (map['name'] as String?) ?? 'Sweet Store',
      slogan: (map['slogan'] as String?) ?? '',
      currencySymbol: (map['currency_symbol'] as String?) ?? '₫',
      storeType: type,
      primaryColor: parseHex(map['primary_color_hex'] as String?, const Color(0xFFE11D48)),
      secondaryColor: parseHex(map['secondary_color_hex'] as String?, const Color(0xFFF59E0B)),
      scaffoldColor: defaultScaffold,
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

  // Preset 1: Cửa hàng bánh kẹo & đồ ngọt cao cấp (Bordeaux Rose Velvet & Amber Honey)
  static const StoreConfig sweetStore = StoreConfig(
    storeName: 'Sweet Store',
    slogan: 'Hương vị ngọt ngào trong từng món bánh',
    storeType: StoreType.bakery,
    primaryColor: Color(0xFFBE123C),
    secondaryColor: Color(0xFFD97706),
    scaffoldColor: Color(0xFFFCF9F5),
    surfaceColor: Colors.white,
    bankCode: 'VCB',
    bankName: 'Vietcombank (CN Bến Thành)',
    bankAccountNumber: '0071 000 888 999',
    bankAccountHolder: 'SWEET STORE CO LTD',
  );

  // Preset 2: Quán Cà phê & Đồ uống (Dark Roasted Espresso & Toffee Caramel)
  static const StoreConfig coffeeShop = StoreConfig(
    storeName: 'Aura Coffee & Tea',
    slogan: 'Cà phê nguyên chất, kết nối cảm xúc',
    storeType: StoreType.coffee,
    primaryColor: Color(0xFF451A03),
    secondaryColor: Color(0xFFB45309),
    scaffoldColor: Color(0xFFFAF6F0),
    surfaceColor: Colors.white,
    bankCode: 'TCB',
    bankName: 'Techcombank (CN Sài Gòn)',
    bankAccountNumber: '1903 888 666 001',
    bankAccountHolder: 'AURA COFFEE AND TEA',
  );

  // Preset 3: Cửa hàng thời trang & Boutique (Minimalist Obsidian Atelier & Warm Ochre)
  static const StoreConfig fashionStore = StoreConfig(
    storeName: 'Urban Style Boutique',
    slogan: 'Thời trang thanh lịch & hiện đại',
    storeType: StoreType.fashion,
    primaryColor: Color(0xFF09090B),
    secondaryColor: Color(0xFF854D0E),
    scaffoldColor: Color(0xFFF8FAFC),
    surfaceColor: Colors.white,
    bankCode: 'MB',
    bankName: 'MB Bank (CN Hội Sở)',
    bankAccountNumber: '8888 6666 9999',
    bankAccountHolder: 'URBAN STYLE BOUTIQUE',
  );

  // Preset 4: Siêu thị thực phẩm sạch & Hàng tiêu dùng (Botanical Emerald & Sunset Tangerine)
  static const StoreConfig groceryStore = StoreConfig(
    storeName: 'Fresh Organics Market',
    slogan: 'Nông sản hữu cơ tươi ngon mỗi ngày',
    storeType: StoreType.grocery,
    primaryColor: Color(0xFF047857),
    secondaryColor: Color(0xFFEA580C),
    scaffoldColor: Color(0xFFF2F9F5),
    surfaceColor: Colors.white,
    bankCode: 'ICB',
    bankName: 'Vietinbank (CN Gia Định)',
    bankAccountNumber: '1088 7766 5544',
    bankAccountHolder: 'FRESH ORGANICS MARKET',
  );
}

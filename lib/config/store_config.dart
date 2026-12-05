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
  final String bankName;
  final String bankAccountNumber;
  final String? bankAccountName;

  const StoreConfig({
    required this.storeName,
    required this.slogan,
    this.currencySymbol = '₫',
    this.storeType = StoreType.bakery,
    this.primaryColor = const Color(0xFFD81B60),
    this.secondaryColor = const Color(0xFFFF8F00),
    this.hotline = '1900 6868',
    this.address = '123 Phố Ẩm Thực, TP. HCM',
    this.bankName = 'Vietcombank (Chi nhánh TP. HCM)',
    this.bankAccountNumber = '0123 456 789',
    this.bankAccountName,
  });

  ThemeData get themeData => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          primary: primaryColor,
          secondary: secondaryColor,
        ),
        appBarTheme: AppBarTheme(
          centerTitle: true,
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );

  String get primaryColorHex => primaryColor.toARGB32().toRadixString(16).toUpperCase();

  // Preset 1: Cửa hàng bánh kẹo (kế thừa từ sweetstore cũ)
  static const StoreConfig sweetStore = StoreConfig(
    storeName: 'Sweet Store',
    slogan: 'Hương vị ngọt ngào trong từng món bánh',
    storeType: StoreType.bakery,
    primaryColor: Color(0xFFD81B60),
    secondaryColor: Color(0xFFFF8F00),
    bankName: 'Vietcombank (CN Bến Thành)',
    bankAccountNumber: '0071 000 888 999',
  );

  // Preset 2: Quán Cà phê & Đồ uống
  static const StoreConfig coffeeShop = StoreConfig(
    storeName: 'Aura Coffee & Tea',
    slogan: 'Cà phê nguyên chất, kết nối cảm xúc',
    storeType: StoreType.coffee,
    primaryColor: Color(0xFF5D4037),
    secondaryColor: Color(0xFF8D6E63),
    bankName: 'Techcombank (CN Sài Gòn)',
    bankAccountNumber: '1903 888 666 001',
  );

  // Preset 3: Cửa hàng thời trang
  static const StoreConfig fashionStore = StoreConfig(
    storeName: 'Urban Style Boutique',
    slogan: 'Thời trang thanh lịch & hiện đại',
    storeType: StoreType.fashion,
    primaryColor: Color(0xFF212121),
    secondaryColor: Color(0xFF757575),
    bankName: 'MB Bank (CN Hội Sở)',
    bankAccountNumber: '8888 6666 9999',
  );
}

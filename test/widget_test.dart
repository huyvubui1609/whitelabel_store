import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whitelabel_store/config/store_config.dart';
import 'package:whitelabel_store/main.dart';
import 'package:whitelabel_store/models/product.dart';
import 'package:whitelabel_store/providers/store_config_provider.dart';
import 'package:whitelabel_store/screens/admin/admin_dashboard_screen.dart';
import 'package:whitelabel_store/screens/customer/cart_screen.dart';
import 'package:whitelabel_store/screens/customer/checkout_screen.dart';
import 'package:whitelabel_store/screens/customer/product_detail_screen.dart';
import 'package:whitelabel_store/screens/customer/store_home_screen.dart';
import 'package:whitelabel_store/services/mock_store_service.dart';

void main() {
  testWidgets('WhiteLabelStoreApp mounts without errors',
      (WidgetTester tester) async {
    final service = MockStoreService()..loadSampleDataFor(StoreType.bakery);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [storeServiceProvider.overrideWithValue(service)],
        child: const WhiteLabelStoreApp(),
      ),
    );
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets(
      'AdminDashboardScreen displays desktop overview and product management',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = MockStoreService()..loadSampleDataFor(StoreType.bakery);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [storeServiceProvider.overrideWithValue(service)],
        child: const MaterialApp(
          home: AdminDashboardScreen(),
        ),
      ),
    );

    // Verify Admin Header
    expect(find.text('Sweet Store — Admin Console'), findsOneWidget);
    expect(find.text('DESKTOP ADMIN'), findsOneWidget);
    expect(find.text('Tổng quan'), findsOneWidget);
    expect(find.text('Sản phẩm'), findsOneWidget);
    expect(find.text('Đơn hàng'), findsOneWidget);

    // Switch to Products tab
    await tester.tap(find.text('Sản phẩm'));
    await tester.pump();
    expect(find.text('Thêm Sản Phẩm Mới'), findsOneWidget);

    // Switch to Orders tab
    await tester.tap(find.text('Đơn hàng'));
    await tester.pump();
    expect(find.textContaining('Quản Lý Đơn Hàng'), findsOneWidget);
  });

  testWidgets('StoreHomeScreen displays catalog, category chips, and search',
      (WidgetTester tester) async {
    final service = MockStoreService()..loadSampleDataFor(StoreType.bakery);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [storeServiceProvider.overrideWithValue(service)],
        child: MaterialApp(
          theme: StoreConfig.sweetStore.themeData,
          home: const StoreHomeScreen(),
        ),
      ),
    );

    expect(find.text('Sweet Store'), findsOneWidget);
    expect(find.text('Tất cả'), findsOneWidget);
    expect(find.text('Bánh Ngọt & Bánh Mì'), findsOneWidget);

    // Search with 300ms debounce
    await tester.enterText(find.byType(TextField), 'Croissant');
    await tester.pump(const Duration(milliseconds: 350));

    // CategoryBar hides when searching, and Croissant remains visible
    expect(find.text('Tất cả'), findsNothing);
    expect(find.textContaining('Croissant'), findsOneWidget);
  });

  testWidgets(
      'ProductDetailScreen allows quantity adjustment and add to cart',
      (WidgetTester tester) async {
    final service = MockStoreService()..clearCart();

    const sampleProduct = Product(
      id: 'test_p1',
      name: 'Bánh Kem Dâu',
      price: 50000,
      imageUrl: 'https://example.com/image.jpg',
      description: 'Mô tả bánh dâu thơm ngon',
      categoryId: 'c_banh',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [storeServiceProvider.overrideWithValue(service)],
        child: MaterialApp(
          theme: StoreConfig.sweetStore.themeData,
          home: const ProductDetailScreen(product: sampleProduct),
        ),
      ),
    );

    expect(find.text('Bánh Kem Dâu'), findsWidgets);
    expect(find.text('50000 ₫'), findsOneWidget);
    expect(find.text('Mô tả bánh dâu thơm ngon'), findsOneWidget);

    // Increment quantity
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);

    // Add to cart
    await tester.tap(find.text('Thêm vào giỏ'));
    await tester.pump();

    expect(service.cart.length, 1);
    expect(service.cart.first.quantity, 2);
    expect(service.cartTotal, 100000);
  });

  testWidgets(
      'CartScreen displays items, updates quantity and shows empty state',
      (WidgetTester tester) async {
    final service = MockStoreService()..clearCart();

    const sampleProduct = Product(
      id: 'test_p1',
      name: 'Bánh Mousse',
      price: 40000,
      imageUrl: 'https://example.com/image.jpg',
      description: 'Ngon',
      categoryId: 'c_banh',
    );

    service.addToCart(sampleProduct, quantity: 1);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [storeServiceProvider.overrideWithValue(service)],
        child: MaterialApp(
          theme: StoreConfig.sweetStore.themeData,
          home: const CartScreen(),
        ),
      ),
    );

    expect(find.text('Giỏ hàng của bạn'), findsOneWidget);
    expect(find.text('Bánh Mousse'), findsOneWidget);
    expect(find.text('40000 ₫'), findsWidgets);

    // Increment quantity in cart
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(service.cart.first.quantity, 2);
    expect(service.cartTotal, 80000);

    // Remove item from cart
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pump();

    expect(service.cart.isEmpty, true);
    expect(find.text('Giỏ hàng đang trống'), findsOneWidget);
  });

  testWidgets(
      'CheckoutScreen validates inputs and completes order creation',
      (WidgetTester tester) async {
    final service = MockStoreService()..clearCart();

    const sampleProduct = Product(
      id: 'test_p1',
      name: 'Bánh Kem',
      price: 60000,
      imageUrl: 'https://example.com/image.jpg',
      description: 'Ngon',
      categoryId: 'c_banh',
    );

    service.addToCart(sampleProduct, quantity: 2);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [storeServiceProvider.overrideWithValue(service)],
        child: MaterialApp(
          theme: StoreConfig.sweetStore.themeData,
          home: const CheckoutScreen(),
        ),
      ),
    );

    expect(find.text('Xác nhận & Thanh toán'), findsOneWidget);
    expect(find.text('120000 ₫'), findsWidgets);

    // Fill form
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Họ và tên khách hàng *'),
        'Nguyễn Văn Test');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Số điện thoại liên hệ *'),
        '0901234567');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Email nhận hóa đơn điện tử *'),
        'test@example.com');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Địa chỉ nhận hàng chi tiết *'),
        '789 Đường ABC, Q.1');

    // Scroll to submit button and tap
    final submitButtonFinder = find.textContaining('Xác nhận đặt hàng');
    await tester.ensureVisible(submitButtonFinder);
    await tester.pump();
    await tester.tap(submitButtonFinder);
    await tester.pump();

    // Verify Success Dialog
    expect(find.text('Đặt hàng thành công!'), findsOneWidget);
    expect(find.text('Email nhận hóa đơn: test@example.com'), findsOneWidget);

    // Verify Order is created in service and cart is cleared
    expect(service.orders.length, greaterThanOrEqualTo(1));
    expect(service.orders.first.customerName, 'Nguyễn Văn Test');
    expect(service.orders.first.totalAmount, 120000);
    expect(service.cart.isEmpty, true);
  });
}

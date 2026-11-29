import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whitelabel_store/config/store_config.dart';
import 'package:whitelabel_store/main.dart';
import 'package:whitelabel_store/screens/admin/admin_dashboard_screen.dart';
import 'package:whitelabel_store/screens/customer/store_home_screen.dart';
import 'package:whitelabel_store/services/mock_store_service.dart';

void main() {
  testWidgets('WhiteLabelStoreApp mounts without errors', (WidgetTester tester) async {
    await tester.pumpWidget(const WhiteLabelStoreApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('AdminDashboardScreen displays desktop overview and product management', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = MockStoreService();
    service.loadSampleDataFor(StoreType.bakery);

    await tester.pumpWidget(
      MaterialApp(
        home: AdminDashboardScreen(
          config: StoreConfig.sweetStore,
          storeService: service,
          onSwitchStore: (_) {},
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
    await tester.pumpAndSettle();
    expect(find.text('Thêm Sản Phẩm Mới'), findsOneWidget);

    // Switch to Orders tab
    await tester.tap(find.text('Đơn hàng'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Quản Lý Đơn Hàng'), findsOneWidget);
  });

  testWidgets('StoreHomeScreen displays catalog and category chips', (WidgetTester tester) async {
    final service = MockStoreService();
    service.loadSampleDataFor(StoreType.bakery);

    await tester.pumpWidget(
      MaterialApp(
        theme: StoreConfig.sweetStore.themeData,
        home: StoreHomeScreen(
          config: StoreConfig.sweetStore,
          storeService: service,
          onSwitchStore: (_) {},
        ),
      ),
    );

    expect(find.text('Sweet Store'), findsOneWidget);
    expect(find.text('Tất cả'), findsOneWidget);
    expect(find.text('Bánh Ngọt & Bánh Mì'), findsOneWidget);
  });
}

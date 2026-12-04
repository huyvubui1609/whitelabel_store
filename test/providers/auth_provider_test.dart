import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whitelabel_store/providers/auth_provider.dart';
import 'package:whitelabel_store/screens/admin/merchant_login_screen.dart';

void main() {
  group('MerchantAuth Provider', () {
    test('defaults to unauthenticated when SupabaseConfig is not configured',
        () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final state = container.read(merchantAuthProvider);
      expect(state.isAuthenticated, isFalse);
      expect(state.userId, isNull);
    });

    test('enterOfflineMode authenticates locally and signOut clears it', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(merchantAuthProvider.notifier).enterOfflineMode();
      expect(container.read(merchantAuthProvider).isAuthenticated, isTrue);
      expect(container.read(merchantAuthProvider).isOfflineBypass, isTrue);

      container.read(merchantAuthProvider.notifier).signOut();
      expect(container.read(merchantAuthProvider).isAuthenticated, isFalse);
    });

    test('signIn returns false with clear message when Supabase is unconfigured',
        () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ok = await container
          .read(merchantAuthProvider.notifier)
          .signIn('merchant@example.com', 'password123');
      expect(ok, isFalse);
      expect(container.read(merchantAuthProvider).errorMessage, isNotNull);
    });
  });

  testWidgets('MerchantLoginScreen validates inputs and supports offline mode',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: MerchantLoginScreen()),
      ),
    );

    expect(find.text('Merchant Admin — Đăng nhập'), findsOneWidget);
    expect(find.text('Tiếp tục chế độ Offline (Local)'), findsOneWidget);

    // Submit empty form -> validation errors appear
    await tester.tap(find.text('Đăng nhập'));
    await tester.pump();
    expect(find.text('Vui lòng nhập email'), findsOneWidget);
    expect(find.text('Mật khẩu tối thiểu 6 ký tự'), findsOneWidget);
  });
}

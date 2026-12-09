import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/store_config.dart';
import 'config/supabase_config.dart';
import 'database/app_database.dart';
import 'providers/auth_provider.dart';
import 'providers/store_config_provider.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/admin/merchant_login_screen.dart';
import 'screens/customer/store_home_screen.dart';
import 'services/drift_store_service.dart';
import 'services/store_service.dart';
import 'services/supabase_store_service.dart';

/// Desktop platforms (macOS & Windows) exclusively operate as Admin / Merchant consoles.
bool get isDesktopPlatform =>
    !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase();
  final driftService = DriftStoreService(db);

  StoreService storeService;
  if (SupabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.anonKey,
      ).timeout(const Duration(seconds: 4));
      final cloudService =
          SupabaseStoreService(Supabase.instance.client, driftService);
      await cloudService
          .syncFromCloud(storeType: StoreConfig.sweetStore.storeType)
          .timeout(const Duration(seconds: 4));
      storeService = cloudService;
    } catch (_) {
      // Fallback to offline Drift storage if network is slow or unavailable
      await driftService.ensureInitialized(StoreConfig.sweetStore.storeType);
      storeService = driftService;
    }
  } else {
    await driftService.ensureInitialized(StoreConfig.sweetStore.storeType);
    storeService = driftService;
  }

  runApp(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        storeServiceProvider.overrideWithValue(storeService),
      ],
      child: const WhiteLabelStoreApp(),
    ),
  );
}

class WhiteLabelStoreApp extends ConsumerWidget {
  const WhiteLabelStoreApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(activeStoreConfigProvider);
    final authState = ref.watch(merchantAuthProvider);

    Widget home;
    if (isDesktopPlatform) {
      home = (SupabaseConfig.isConfigured && !authState.isAuthenticated)
          ? const MerchantLoginScreen()
          : const AdminDashboardScreen();
    } else {
      home = const StoreHomeScreen();
    }

    return MaterialApp(
      title: config.storeName,
      debugShowCheckedModeBanner: false,
      theme: config.themeData,
      darkTheme: config.darkThemeData,
      themeMode: ThemeMode.system,
      home: home,
    );
  }
}

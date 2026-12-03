import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'config/store_config.dart';
import 'database/app_database.dart';
import 'providers/store_config_provider.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/customer/store_home_screen.dart';
import 'services/drift_store_service.dart';

/// Desktop platforms (macOS & Windows) exclusively operate as Admin / Merchant consoles.
bool get isDesktopPlatform =>
    !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase();
  final storeService = DriftStoreService(db);
  await storeService.ensureInitialized(StoreConfig.sweetStore.storeType);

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

    return MaterialApp(
      title: config.storeName,
      debugShowCheckedModeBanner: false,
      theme: config.themeData,
      // Desktop (macOS, Windows): Admin Console ONLY
      // Mobile (Android, iOS) & Web: Full Customer Storefront (with admin access option)
      home: isDesktopPlatform
          ? const AdminDashboardScreen()
          : const StoreHomeScreen(),
    );
  }
}

import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'config/store_config.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/customer/store_home_screen.dart';
import 'services/mock_store_service.dart';
import 'services/store_service.dart';

/// Desktop platforms (macOS & Windows) exclusively operate as Admin / Merchant consoles.
bool get isDesktopPlatform =>
    !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

void main() {
  runApp(const WhiteLabelStoreApp());
}

class WhiteLabelStoreApp extends StatefulWidget {
  const WhiteLabelStoreApp({super.key});

  @override
  State<WhiteLabelStoreApp> createState() => _WhiteLabelStoreAppState();
}

class _WhiteLabelStoreAppState extends State<WhiteLabelStoreApp> {
  StoreConfig _currentConfig = StoreConfig.sweetStore;
  final StoreService _storeService = MockStoreService();

  @override
  void initState() {
    super.initState();
    _storeService.loadSampleDataFor(_currentConfig.storeType);
  }

  void _switchStore(StoreConfig config) {
    setState(() {
      _currentConfig = config;
      _storeService.loadSampleDataFor(config.storeType);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: _currentConfig.storeName,
      debugShowCheckedModeBanner: false,
      theme: _currentConfig.themeData,
      // Desktop (macOS, Windows): Admin Console ONLY
      // Mobile (Android, iOS) & Web: Full Customer Storefront (with admin access option)
      home: isDesktopPlatform
          ? AdminDashboardScreen(
              config: _currentConfig,
              storeService: _storeService,
              onSwitchStore: _switchStore,
            )
          : StoreHomeScreen(
              config: _currentConfig,
              storeService: _storeService,
              onSwitchStore: _switchStore,
            ),
    );
  }
}

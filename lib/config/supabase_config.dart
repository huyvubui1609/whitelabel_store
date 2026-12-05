import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase project configuration injected via `--dart-define` or `--dart-define-from-file=.env`.
///
/// Run with:
/// `flutter run --dart-define-from-file=.env`
class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Detects if the configured key is accidentally a Supabase `service_role` key.
  /// The `service_role` key bypasses all RLS policies and must NEVER be embedded in client builds.
  static bool get hasServiceRoleLeak {
    if (anonKey.isEmpty) return false;
    if (anonKey.contains('service_role')) return true;
    try {
      final parts = anonKey.split('.');
      if (parts.length >= 2) {
        final normalized = base64Url.normalize(parts[1]);
        final decoded = utf8.decode(base64Url.decode(normalized));
        return decoded.contains('"role":"service_role"');
      }
    } catch (_) {}
    return false;
  }

  static bool get isConfigured =>
      url.isNotEmpty && anonKey.isNotEmpty && !hasServiceRoleLeak;

  /// Returns true only if credentials exist AND [Supabase.initialize] has run.
  static bool get isInitialized {
    if (!isConfigured) return false;
    try {
      Supabase.instance;
      return true;
    } catch (_) {
      return false;
    }
  }
}


import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase project configuration injected via `--dart-define` or `--dart-define-from-file=.env`.
///
/// Run with:
/// `flutter run --dart-define-from-file=.env`
class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;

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


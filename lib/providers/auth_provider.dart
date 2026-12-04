import 'dart:async';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

part 'auth_provider.g.dart';

class MerchantAuthState {
  final String? userId;
  final String? email;
  final bool isLoading;
  final String? errorMessage;
  final bool isOfflineBypass;

  const MerchantAuthState({
    this.userId,
    this.email,
    this.isLoading = false,
    this.errorMessage,
    this.isOfflineBypass = false,
  });

  bool get isAuthenticated => userId != null || isOfflineBypass;

  MerchantAuthState copyWith({
    String? userId,
    String? email,
    bool? isLoading,
    String? errorMessage,
    bool? isOfflineBypass,
    bool clearUser = false,
    bool clearError = false,
  }) {
    return MerchantAuthState(
      userId: clearUser ? null : (userId ?? this.userId),
      email: clearUser ? null : (email ?? this.email),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isOfflineBypass: isOfflineBypass ?? this.isOfflineBypass,
    );
  }
}

@riverpod
class MerchantAuth extends _$MerchantAuth {
  StreamSubscription<AuthState>? _authSub;

  @override
  MerchantAuthState build() {
    if (!SupabaseConfig.isConfigured) {
      return const MerchantAuthState();
    }

    final auth = Supabase.instance.client.auth;
    _authSub?.cancel();
    _authSub = auth.onAuthStateChange.listen((data) {
      final user = data.session?.user;
      if (user != null) {
        state = MerchantAuthState(userId: user.id, email: user.email);
      } else {
        state = const MerchantAuthState();
      }
    });
    ref.onDispose(() => _authSub?.cancel());

    final user = auth.currentUser;
    return MerchantAuthState(userId: user?.id, email: user?.email);
  }

  Future<bool> signIn(String email, String password) async {
    if (!SupabaseConfig.isConfigured) {
      state = state.copyWith(
        errorMessage: 'Chưa cấu hình SUPABASE_URL / SUPABASE_ANON_KEY.',
      );
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res = await Supabase.instance.client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = res.user;
      state = MerchantAuthState(userId: user?.id, email: user?.email);
      return user != null;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> signUp(String email, String password) async {
    if (!SupabaseConfig.isConfigured) {
      state = state.copyWith(
        errorMessage: 'Chưa cấu hình SUPABASE_URL / SUPABASE_ANON_KEY.',
      );
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res = await Supabase.instance.client.auth.signUp(
        email: email.trim(),
        password: password,
      );
      final user = res.user;
      if (user != null && res.session == null) {
        state = state.copyWith(
          isLoading: false,
          errorMessage:
              'Đã tạo tài khoản. Vui lòng xác nhận email trước khi đăng nhập.',
        );
        return false;
      }
      state = MerchantAuthState(userId: user?.id, email: user?.email);
      return user != null;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> resetPassword(String email) async {
    if (!SupabaseConfig.isConfigured) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(email.trim());
      state = state.copyWith(isLoading: false);
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<void> signOut() async {
    if (SupabaseConfig.isConfigured) {
      await Supabase.instance.client.auth.signOut();
    }
    state = const MerchantAuthState();
  }

  /// Allows local SQLite Admin mode when Supabase env vars are not configured.
  void enterOfflineMode() {
    state = const MerchantAuthState(isOfflineBypass: true);
  }
}

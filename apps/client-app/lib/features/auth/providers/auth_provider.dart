import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/supabase/supabase_client.dart';

// ── Auth State Stream ─────────────────────────────────────────
final authStateProvider = StreamProvider<AuthState>((ref) {
  return supabase.auth.onAuthStateChange;
});

final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(authStateProvider).whenData((s) => s.session?.user).valueOrNull;
});

final isLoggedInProvider = Provider<bool>((ref) {
  return ref.watch(currentUserProvider) != null;
});

// ── Auth Notifier ─────────────────────────────────────────────
sealed class AuthResult {
  const AuthResult();
}

class AuthSuccess extends AuthResult {
  final Session session;
  const AuthSuccess(this.session);
}

class AuthError extends AuthResult {
  final String message;
  const AuthError(this.message);
}

class AuthOtpRequired extends AuthResult {
  final String email;
  final String otpType; // 'signup' | 'email'
  const AuthOtpRequired(this.email, this.otpType);
}

class AuthPasswordResetSent extends AuthResult {
  const AuthPasswordResetSent();
}

class AuthNotifier extends StateNotifier<AsyncValue<void>> {
  AuthNotifier() : super(const AsyncValue.data(null));

  final _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);

  // ── Google Sign-In ─────────────────────────────────────────
  Future<AuthResult> signInWithGoogle() async {
    state = const AsyncValue.loading();
    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        state = const AsyncValue.data(null);
        return const AuthError('ยกเลิกการลงชื่อเข้าใช้');
      }
      final auth = await googleUser.authentication;
      final result = await supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: auth.idToken!,
        accessToken: auth.accessToken,
      );
      state = const AsyncValue.data(null);
      return AuthSuccess(result.session!);
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
      return AuthError(e.toString());
    }
  }

  // ── Email / Password Login ──────────────────────────────────
  Future<AuthResult> signInWithEmail(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      final result = await supabase.auth.signInWithPassword(email: email, password: password);
      state = const AsyncValue.data(null);
      return AuthSuccess(result.session!);
    } on AuthException catch (e) {
      state = const AsyncValue.data(null);
      if (e.message.contains('Email not confirmed')) {
        await supabase.auth.resend(type: OtpType.signup, email: email);
        return AuthOtpRequired(email, 'signup');
      }
      return AuthError(e.message);
    } catch (e) {
      state = const AsyncValue.data(null);
      return AuthError(e.toString());
    }
  }

  // ── Register ───────────────────────────────────────────────
  Future<AuthResult> signUp(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      await supabase.auth.signUp(email: email, password: password);
      state = const AsyncValue.data(null);
      return AuthOtpRequired(email, 'signup');
    } on AuthException catch (e) {
      state = const AsyncValue.data(null);
      return AuthError(e.message);
    } catch (e) {
      state = const AsyncValue.data(null);
      return AuthError(e.toString());
    }
  }

  // ── OTP Verification ───────────────────────────────────────
  Future<AuthResult> verifyOtp(String email, String token, String type) async {
    state = const AsyncValue.loading();
    try {
      final result = await supabase.auth.verifyOTP(
        email: email,
        token: token,
        type: type == 'signup' ? OtpType.signup : OtpType.email,
      );
      state = const AsyncValue.data(null);
      return AuthSuccess(result.session!);
    } on AuthException catch (e) {
      state = const AsyncValue.data(null);
      return AuthError(e.message);
    } catch (e) {
      state = const AsyncValue.data(null);
      return AuthError(e.toString());
    }
  }

  // ── Forgot Password ────────────────────────────────────────
  Future<AuthResult> sendPasswordReset(String email) async {
    state = const AsyncValue.loading();
    try {
      await supabase.auth.resetPasswordForEmail(email);
      state = const AsyncValue.data(null);
      return const AuthPasswordResetSent();
    } on AuthException catch (e) {
      state = const AsyncValue.data(null);
      return AuthError(e.message);
    } catch (e) {
      state = const AsyncValue.data(null);
      return AuthError(e.toString());
    }
  }

  // ── Sign Out ──────────────────────────────────────────────
  Future<void> signOut() async {
    await _googleSignIn.signOut().catchError((_) => null);
    await supabase.auth.signOut();
  }
}

final authNotifierProvider = StateNotifierProvider<AuthNotifier, AsyncValue<void>>(
  (_) => AuthNotifier(),
);

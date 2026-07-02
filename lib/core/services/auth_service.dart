import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:crypto/crypto.dart';

/// Manages authentication via Apple Sign In, Google Sign In + Supabase Auth.
/// Works alongside GuestSessionService — guests can upgrade to a real account.
class AuthService extends ChangeNotifier {
  final _supabase = Supabase.instance.client;

  User? get currentUser => _supabase.auth.currentUser;
  bool get isLoggedIn => currentUser != null;

  String? get displayName {
    final meta = currentUser?.userMetadata;
    if (meta == null) return null;
    return meta['full_name'] as String? ??
        meta['given_name'] as String? ??
        currentUser?.email;
  }

  String? get email => currentUser?.email;

  /// Listen to auth state changes and notify widgets.
  AuthService() {
    _supabase.auth.onAuthStateChange.listen((data) {
      debugPrint('AuthService: state=${data.event}');
      notifyListeners();
    });
  }

  /// Native Apple Sign In → Supabase signInWithIdToken
  Future<AuthResponse> signInWithApple() async {
    final rawNonce = _supabase.auth.generateRawNonce();
    final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();

    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
      nonce: hashedNonce,
    );

    final idToken = credential.identityToken;
    if (idToken == null) {
      throw const AuthException(
        'Could not find ID Token from generated credential.',
      );
    }

    final authResponse = await _supabase.auth.signInWithIdToken(
      provider: OAuthProvider.apple,
      idToken: idToken,
      nonce: rawNonce,
    );

    // Apple only provides the user's full name on the FIRST sign-in.
    // Capture it now or it's gone forever.
    if (credential.givenName != null || credential.familyName != null) {
      final nameParts = <String>[];
      if (credential.givenName != null) nameParts.add(credential.givenName!);
      if (credential.familyName != null) nameParts.add(credential.familyName!);

      final fullName = nameParts.join(' ');

      await _supabase.auth.updateUser(
        UserAttributes(
          data: {
            'full_name': fullName,
            'given_name': credential.givenName,
            'family_name': credential.familyName,
          },
        ),
      );
      debugPrint('AuthService: Saved full name: $fullName');
    }

    notifyListeners();
    return authResponse;
  }

  /// Native Google Sign In → Supabase signInWithIdToken
  Future<AuthResponse> signInWithGoogle() async {
    const webClientId =
        '787640831436-vuokh56ksp0g9co0gsaks8g1vn7300uq.apps.googleusercontent.com';

    final googleSignIn = GoogleSignIn(
      serverClientId: webClientId,
    );

    final googleUser = await googleSignIn.signIn();
    if (googleUser == null) {
      throw const AuthException('Google sign-in was cancelled.');
    }

    final googleAuth = await googleUser.authentication;
    final idToken = googleAuth.idToken;
    final accessToken = googleAuth.accessToken;

    if (idToken == null) {
      throw const AuthException(
        'Could not find ID Token from Google sign-in.',
      );
    }

    final authResponse = await _supabase.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: accessToken,
    );

    notifyListeners();
    return authResponse;
  }

  /// Migrate guest session data (likes, follows, views) to the authenticated user.
  Future<void> migrateGuestData(String sessionId) async {
    if (!isLoggedIn) return;
    final userId = currentUser!.id;

    try {
      await _supabase.rpc('migrate_guest_to_user', params: {
        'p_session_id': sessionId,
        'p_user_id': userId,
      });
      debugPrint('AuthService: Migrated guest data for session $sessionId → user $userId');
    } catch (e) {
      debugPrint('AuthService: Migration failed (non-critical): $e');
    }
  }

  /// Sign out → returns to guest mode.
  Future<void> signOut() async {
    await _supabase.auth.signOut();
    notifyListeners();
    debugPrint('AuthService: Signed out');
  }
}

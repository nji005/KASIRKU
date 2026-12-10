import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:kasirku/models/user_model.dart';

/// Domain exception for authentication failures with Indonesian UI copy.
class AuthFailureException implements Exception {
  const AuthFailureException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

/// Firebase Authentication & Google Sign-In (v7) service supporting persistent
/// login sessions across app restarts.
class AuthService extends GetxService {
  /// Web OAuth 2.0 client ID (`client_type: 3` from `android/app/google-services.json`),
  /// required by `google_sign_in` v7 on Android to receive an `idToken` for Firebase Auth.
  static const String _googleServerClientId =
      '614487189495-5dvql4nqllldclcu25k0nj8e554a8b5j.apps.googleusercontent.com';

  static const List<String> _googleScopes = <String>['email', 'profile'];

  Future<void>? _googleInitFuture;
  bool _googleInitialized = false;

  bool get isFirebaseReady => Firebase.apps.isNotEmpty;

  FirebaseAuth get _auth {
    if (!isFirebaseReady) {
      throw const AuthFailureException(
        'Firebase belum dikonfigurasi. Tambahkan konfigurasi Firebase terlebih dahulu.',
        code: 'firebase-not-initialized',
      );
    }
    return FirebaseAuth.instance;
  }

  /// Current active Firebase user (persisted automatically by FirebaseAuth on mobile).
  User? get currentFirebaseUser =>
      isFirebaseReady ? FirebaseAuth.instance.currentUser : null;

  String? get currentUid => currentFirebaseUser?.uid;

  bool get isLoggedIn => currentFirebaseUser != null;

  /// Reactive authentication session stream.
  Stream<User?> get authStateChanges {
    if (!isFirebaseReady) {
      return Stream<User?>.value(null);
    }
    return FirebaseAuth.instance.authStateChanges();
  }

  Future<void> _ensureGoogleSignInInitialized() {
    if (_googleInitialized) return Future<void>.value();
    _googleInitFuture ??= GoogleSignIn.instance
        .initialize(
          serverClientId: kIsWeb ? null : _googleServerClientId,
        )
        .then((_) {
      _googleInitialized = true;
    }).catchError((Object e) {
      _googleInitFuture = null;
      throw e;
    });
    return _googleInitFuture!;
  }

  /// Signs in an existing warung owner with email and password.
  Future<UserModel> loginWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthFailureException(
          'Gagal masuk akun. Silakan coba lagi.',
        );
      }
      return await _resolveUserProfile(user);
    } on FirebaseAuthException catch (e) {
      throw AuthFailureException(_mapAuthError(e.code), code: e.code);
    } on AuthFailureException {
      rethrow;
    } catch (e) {
      throw AuthFailureException('Terjadi kesalahan saat masuk: $e');
    }
  }

  /// Performs interactive Google Sign-In (v7) and exchanges the ID token with Firebase Auth.
  /// Returns `null` when the user cancels the Google account chooser popup cleanly.
  Future<UserModel?> signInWithGoogle() async {
    try {
      final auth = _auth;
      await _ensureGoogleSignInInitialized();

      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw const AuthFailureException(
          'Masuk dengan Google tidak didukung pada perangkat ini.',
          code: 'unsupported-platform',
        );
      }

      final GoogleSignInAccount account = await GoogleSignIn.instance
          .authenticate(scopeHint: _googleScopes);

      final GoogleSignInAuthentication googleAuth = account.authentication;
      final String? idToken = googleAuth.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AuthFailureException(
          'Token Google tidak diterima. Pastikan SHA-1 dan Web Client ID di Firebase sudah sesuai.',
          code: 'missing-id-token',
        );
      }

      String? accessToken;
      try {
        final GoogleSignInClientAuthorization? authorization = await account
            .authorizationClient
            .authorizationForScopes(_googleScopes);
        accessToken = authorization?.accessToken;
      } catch (e) {
        debugPrint('AuthService optional Google accessToken skipped: $e');
      }

      final OAuthCredential credential = GoogleAuthProvider.credential(
        idToken: idToken,
        accessToken: accessToken,
      );

      final UserCredential userCredential =
          await auth.signInWithCredential(credential);
      final User? user = userCredential.user;
      if (user == null) {
        throw const AuthFailureException(
          'Gagal menghubungkan akun Google. Silakan coba lagi.',
        );
      }

      final profile = await _resolveUserProfile(
        user,
        fallbackShopName: account.displayName,
        fallbackPhotoUrl: account.photoUrl,
        createIfMissing: true,
      );
      return profile;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      throw AuthFailureException(
        _mapGoogleSignInError(e),
        code: e.code.name,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailureException(_mapAuthError(e.code), code: e.code);
    } on AuthFailureException {
      rethrow;
    } catch (e) {
      throw AuthFailureException('Gagal masuk dengan Google: $e');
    }
  }

  /// Registers a new warung owner account and saves their profile to Firestore.
  Future<UserModel> registerWithEmail({
    required String email,
    required String password,
    required String namaToko,
    String alamatToko = '',
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthFailureException(
          'Gagal membuat akun. Silakan coba lagi.',
        );
      }

      final cleanShopName = namaToko.trim();
      await user.updateDisplayName(cleanShopName);

      final profile = UserModel(
        uid: user.uid,
        email: user.email ?? email.trim(),
        namaToko: cleanShopName,
        alamatToko: alamatToko.trim(),
        photoUrl: user.photoURL,
        createdAt: DateTime.now(),
      );

      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set(profile.toJson(), SetOptions(merge: true));
      } catch (e) {
        debugPrint('AuthService profile sync deferred: $e');
      }

      return profile;
    } on FirebaseAuthException catch (e) {
      throw AuthFailureException(_mapAuthError(e.code), code: e.code);
    } on AuthFailureException {
      rethrow;
    } catch (e) {
      throw AuthFailureException('Terjadi kesalahan saat mendaftar: $e');
    }
  }

  /// Loads the currently signed-in user's profile (gracefully works offline via Firebase cache).
  Future<UserModel?> getCurrentUserProfile() async {
    final user = currentFirebaseUser;
    if (user == null) return null;
    return _resolveUserProfile(user);
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailureException(_mapAuthError(e.code), code: e.code);
    } on AuthFailureException {
      rethrow;
    } catch (e) {
      throw AuthFailureException('Gagal mengirim tautan reset sandi: $e');
    }
  }

  /// Signs out from both GoogleSignIn (so account chooser appears next time)
  /// and FirebaseAuth, bounded with safe timeouts so logout can never hang.
  Future<void> logout() async {
    try {
      await _ensureGoogleSignInInitialized()
          .timeout(const Duration(seconds: 2));
      await GoogleSignIn.instance
          .signOut()
          .timeout(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('AuthService Google signOut skipped: $e');
    }

    if (!isFirebaseReady) return;
    try {
      await FirebaseAuth.instance
          .signOut()
          .timeout(const Duration(seconds: 5));
    } on TimeoutException {
      debugPrint('AuthService Firebase signOut timed out; continuing logout.');
    } on FirebaseAuthException catch (e) {
      throw AuthFailureException(_mapAuthError(e.code), code: e.code);
    } catch (e) {
      throw AuthFailureException('Gagal keluar akun: $e');
    }
  }

  Future<UserModel> _resolveUserProfile(
    User user, {
    String? fallbackShopName,
    String? fallbackPhotoUrl,
    bool createIfMissing = false,
  }) async {
    final preferredName =
        (user.displayName?.trim().isNotEmpty == true)
            ? user.displayName!.trim()
            : (fallbackShopName?.trim().isNotEmpty == true)
                ? fallbackShopName!.trim()
                : 'Warung KASIRKU';

    final fallback = UserModel(
      uid: user.uid,
      email: user.email ?? '',
      namaToko: preferredName,
      photoUrl: user.photoURL ?? fallbackPhotoUrl,
      createdAt: user.metadata.creationTime ?? DateTime.now(),
    );

    try {
      final docRef =
          FirebaseFirestore.instance.collection('users').doc(user.uid);
      final doc = await docRef.get().timeout(const Duration(seconds: 6));

      if (doc.exists && doc.data() != null) {
        return UserModel.fromJson({
          ...doc.data()!,
          'uid': user.uid,
        });
      }

      if (createIfMissing) {
        await docRef
            .set(fallback.toJson(), SetOptions(merge: true))
            .timeout(const Duration(seconds: 6));
      }
    } catch (e) {
      debugPrint('AuthService offline profile fallback: $e');
    }

    return fallback;
  }

  String _mapGoogleSignInError(GoogleSignInException e) {
    return switch (e.code) {
      GoogleSignInExceptionCode.clientConfigurationError ||
      GoogleSignInExceptionCode.providerConfigurationError =>
        'Konfigurasi Google Sign-In belum cocok (periksa SHA-1 & OAuth di Firebase Console).',
      GoogleSignInExceptionCode.uiUnavailable =>
        'Popup akun Google tidak tersedia saat ini. Coba lagi beberapa saat.',
      GoogleSignInExceptionCode.userMismatch =>
        'Akun Google tidak cocok dengan sesi sebelumnya. Silakan coba lagi.',
      _ => (e.description?.toLowerCase().contains('network') ?? false)
          ? 'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.'
          : 'Gagal masuk dengan Google (${e.code.name}). Periksa koneksi & konfigurasi Firebase.',
    };
  }

  String _mapAuthError(String code) {
    return switch (code) {
      'invalid-email' => 'Format alamat email tidak valid.',
      'user-disabled' => 'Akun ini telah dinonaktifkan.',
      'user-not-found' => 'Akun dengan email tersebut tidak ditemukan.',
      'wrong-password' => 'Kata sandi salah. Silakan periksa kembali.',
      'invalid-credential' => 'Email atau kata sandi tidak sesuai.',
      'email-already-in-use' => 'Email sudah terdaftar. Silakan masuk akun.',
      'account-exists-with-different-credential' =>
        'Email ini sudah terdaftar dengan metode masuk lain.',
      'weak-password' => 'Kata sandi terlalu lemah (minimal 6 karakter).',
      'operation-not-allowed' =>
        'Metode login ini belum diaktifkan di Firebase Console.',
      'too-many-requests' =>
        'Terlalu banyak percobaan. Silakan tunggu beberapa saat.',
      'network-request-failed' =>
        'Tidak ada koneksi internet. Periksa jaringan Anda.',
      _ => 'Autentikasi gagal ($code). Silakan coba lagi.',
    };
  }
}

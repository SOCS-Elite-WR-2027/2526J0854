import 'dart:convert';
import 'dart:math';
import 'dart:async';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthUser {
  const AuthUser({
    required this.uid,
    required this.email,
    this.displayName,
  });

  final String uid;
  final String email;
  final String? displayName;

  static AuthUser? fromFirebase(User? user) {
    if (user == null) return null;
    return AuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
    );
  }
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  static const String _accountsKey = 'stocka_local_accounts';
  static const String _sessionKey = 'stocka_local_session';

  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();
  StreamSubscription<AuthUser?>? _firebaseSubscription;

  bool _usesFirebase = false;
  AuthUser? _currentUser;
  String? setupError;

  bool get usesFirebase => _usesFirebase;
  Stream<AuthUser?> get authStateChanges => _controller.stream;
  AuthUser? get currentUser => _usesFirebase
      ? AuthUser.fromFirebase(FirebaseAuth.instance.currentUser)
      : _currentUser;

  Future<void> configure({
    required bool firebaseConfigured,
    String? firebaseSetupError,
  }) async {
    _usesFirebase = firebaseConfigured;
    setupError = firebaseSetupError;
    await _firebaseSubscription?.cancel();
    _firebaseSubscription = null;
    if (firebaseConfigured) {
      _firebaseSubscription = FirebaseAuth.instance
          .authStateChanges()
          .map(AuthUser.fromFirebase)
          .listen(_controller.add);
      return;
    }

    final SharedPreferences preferences =
        await SharedPreferences.getInstance();
    _currentUser = _readSession(preferences);
    _controller.add(_currentUser);
  }

  Future<AuthUser> register({
    required String email,
    required String password,
    required String username,
  }) async {
    final String normalizedEmail = email.trim().toLowerCase();
    final String normalizedName = username.trim();

    if (_usesFirebase) {
      try {
        final UserCredential credential = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(
              email: normalizedEmail,
              password: password,
            );
        await credential.user?.updateDisplayName(normalizedName);
        final AuthUser user = AuthUser(
          uid: credential.user!.uid,
          email: credential.user!.email ?? normalizedEmail,
          displayName: normalizedName,
        );
        return user;
      } on FirebaseAuthException catch (error) {
        throw AuthFailure(_mapFirebaseError(error));
      }
    }

    final SharedPreferences preferences =
        await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> accounts = _readAccounts(preferences);
    if (accounts.any((Map<String, dynamic> a) => a['email'] == normalizedEmail)) {
      throw const AuthFailure('An account already uses this email.');
    }

    final String salt = _createSalt();
    final Map<String, dynamic> account = <String, dynamic>{
      'id': 'local_${DateTime.now().microsecondsSinceEpoch}',
      'email': normalizedEmail,
      'username': normalizedName,
      'salt': salt,
      'passwordHash': _hashPassword(password, salt),
      'createdAt': DateTime.now().toIso8601String(),
    };
    accounts.add(account);
    await _saveAccounts(preferences, accounts);

    final AuthUser user = AuthUser(
      uid: account['id'] as String,
      email: normalizedEmail,
      displayName: normalizedName,
    );
    await _saveSession(preferences, user);
    return user;
  }

  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    final String normalizedEmail = email.trim().toLowerCase();

    if (_usesFirebase) {
      try {
        final UserCredential credential = await FirebaseAuth.instance
            .signInWithEmailAndPassword(
              email: normalizedEmail,
              password: password,
            );
        return AuthUser(
          uid: credential.user!.uid,
          email: credential.user!.email ?? normalizedEmail,
          displayName: credential.user!.displayName,
        );
      } on FirebaseAuthException catch (error) {
        throw AuthFailure(_mapFirebaseError(error));
      }
    }

    final SharedPreferences preferences =
        await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> accounts = _readAccounts(preferences);
    final Map<String, dynamic>? account = _findAccount(accounts, normalizedEmail);
    if (account == null ||
        account['passwordHash'] != _hashPassword(password, account['salt'] as String)) {
      throw const AuthFailure('The email or password is incorrect.');
    }

    final AuthUser user = AuthUser(
      uid: account['id'] as String,
      email: normalizedEmail,
      displayName: account['username'] as String?,
    );
    await _saveSession(preferences, user);
    return user;
  }

  Future<void> updateDisplayName(String name) async {
    final String normalizedName = name.trim();
    if (_usesFirebase) {
      await FirebaseAuth.instance.currentUser?.updateDisplayName(normalizedName);
      return;
    }
    final SharedPreferences preferences =
        await SharedPreferences.getInstance();
    final AuthUser? user = _currentUser;
    if (user == null) return;
    final List<Map<String, dynamic>> accounts = _readAccounts(preferences);
    final int index = accounts.indexWhere(
      (Map<String, dynamic> a) => a['id'] == user.uid,
    );
    if (index != -1) {
      accounts[index]['username'] = normalizedName;
      await _saveAccounts(preferences, accounts);
    }
    final AuthUser updated = AuthUser(
      uid: user.uid,
      email: user.email,
      displayName: normalizedName,
    );
    _currentUser = updated;
    await _saveSession(preferences, updated);
  }

  Future<void> sendPasswordReset(String email) async {
    if (_usesFirebase) {
      try {
        await FirebaseAuth.instance.sendPasswordResetEmail(
          email: email.trim().toLowerCase(),
        );
      } on FirebaseAuthException catch (error) {
        throw AuthFailure(_mapFirebaseError(error));
      }
      return;
    }
    throw const AuthFailure(
      'Password reset requires Firebase configuration for this account.',
    );
  }

  Future<void> signOut() async {
    if (_usesFirebase) {
      await FirebaseAuth.instance.signOut();
      return;
    }
    final SharedPreferences preferences =
        await SharedPreferences.getInstance();
    await preferences.remove(_sessionKey);
    _currentUser = null;
    _controller.add(null);
  }

  Future<void> _saveAccounts(
    SharedPreferences preferences,
    List<Map<String, dynamic>> accounts,
  ) async {
    await preferences.setString(_accountsKey, jsonEncode(accounts));
  }

  List<Map<String, dynamic>> _readAccounts(SharedPreferences preferences) {
    final String? raw = preferences.getString(_accountsKey);
    if (raw == null || raw.isEmpty) return <Map<String, dynamic>>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return <Map<String, dynamic>>[];
      return decoded
          .whereType<Map<String, dynamic>>()
          .toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  Map<String, dynamic>? _findAccount(
    List<Map<String, dynamic>> accounts,
    String email,
  ) {
    for (final Map<String, dynamic> account in accounts) {
      if (account['email'] == email) return account;
    }
    return null;
  }

  AuthUser? _readSession(SharedPreferences preferences) {
    final String? raw = preferences.getString(_sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final Map<String, dynamic> decoded =
          jsonDecode(raw) as Map<String, dynamic>;
      return AuthUser(
        uid: decoded['uid'] as String,
        email: decoded['email'] as String,
        displayName: decoded['displayName'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveSession(
    SharedPreferences preferences,
    AuthUser user,
  ) async {
    _currentUser = user;
    await preferences.setString(
      _sessionKey,
      jsonEncode(<String, dynamic>{
        'uid': user.uid,
        'email': user.email,
        'displayName': user.displayName,
      }),
    );
    _controller.add(user);
  }

  String _createSalt() {
    final Random random = Random.secure();
    final List<int> bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64.encode(bytes);
  }

  String _hashPassword(String password, String salt) {
    final List<int> key = utf8.encode(password);
    Digest digest = Hmac(sha256, key).convert(utf8.encode(salt));
    for (int i = 0; i < 1000; i++) {
      digest = Hmac(sha256, key).convert(digest.bytes);
    }
    return digest.toString();
  }

  String _mapFirebaseError(FirebaseAuthException error) {
    return switch (error.code) {
      'invalid-email' => 'Enter a valid email address.',
      'user-disabled' => 'This account has been disabled.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'The email or password is incorrect.',
      'email-already-in-use' => 'An account already uses this email.',
      'weak-password' => 'Choose a stronger password.',
      'too-many-requests' => 'Too many attempts. Please wait and try again.',
      'network-request-failed' =>
        'A network error occurred. Check your connection and try again.',
      'operation-not-allowed' =>
        'Email and password sign-in is not enabled for this Firebase project.',
      'invalid-api-key' =>
        'Firebase client configuration is invalid. Check the configured API key.',
      _ => 'Authentication failed. Please try again.',
    };
  }
}

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/keeper_account.dart';
import 'keeper_auth_repository.dart';

// Implementasi autentikasi Keeper menggunakan Firebase Authentication
// dan penyimpanan profil menggunakan Cloud Firestore
class FirebaseKeeperAuthRepository implements KeeperAuthRepository {
  FirebaseKeeperAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  // Batas tunggu satu tahap jaringan
  static const Duration _networkTimeout = Duration(seconds: 30);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  // Menjalankan satu tahap jaringan dengan batas waktu
  Future<T> _timed<T>(String step, Future<T> Function() action) async {
    final stopwatch = Stopwatch()..start();
    try {
      return await action().timeout(_networkTimeout);
    } finally {
      if (kDebugMode) {
        debugPrint('[Auth] $step: ${stopwatch.elapsedMilliseconds} ms');
      }
    }
  }

  @override
  Future<KeeperAccount?> currentAccount() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    return _loadAccount(user);
  }

  @override
  Future<KeeperAccount> register({
    required String email,
    required String password,
    required String keeperName,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    final normalizedName = keeperName.trim();

    try {
      final credential = await _timed(
        'createUser',
        () => _auth.createUserWithEmailAndPassword(
          email: normalizedEmail,
          password: password,
        ),
      );
      final user = credential.user;
      if (user == null) throw StateError('Firebase tidak mengembalikan akun.');

      return await _saveProfile(
        user,
        email: normalizedEmail,
        keeperName: normalizedName,
      );
    } on FirebaseAuthException catch (error) {
      if (error.code == 'email-already-in-use') {
        throw KeeperAccountAlreadyExistsException();
      }
      if (error.code == 'weak-password') {
        throw StateError('Kata sandi tidak memenuhi kebijakan Firebase.');
      }
      rethrow;
    }
  }

  @override
  Future<KeeperAccount> completeProfile(String keeperName) {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Tidak ada akun yang sedang masuk.');
    }
    return _saveProfile(
      user,
      email: _normalizeEmail(user.email ?? ''),
      keeperName: keeperName.trim(),
    );
  }

  Future<KeeperAccount> _saveProfile(
    User user, {
    required String email,
    required String keeperName,
  }) async {
    await _timed(
      'saveProfile',
      () => Future.wait<void>([
        user.updateDisplayName(keeperName),
        _users.doc(user.uid).set(
          {
            'email': email,
            'keeperName': keeperName,
            'createdAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        ),
      ]),
    );
    return KeeperAccount(id: user.uid, email: email, name: keeperName);
  }

  @override
  Future<KeeperAccount> signIn(String email, String password) async {
    try {
      final credential = await _timed(
        'signIn',
        () => _auth.signInWithEmailAndPassword(
          email: _normalizeEmail(email),
          password: password,
        ),
      );
      final user = credential.user;
      if (user == null) throw StateError('Firebase tidak mengembalikan akun.');

      final account = await _loadAccount(user);
      _syncProfileInBackground(account);
      return account;
    } on FirebaseAuthException catch (error) {
      switch (error.code) {
        case 'user-not-found':
          throw KeeperAccountNotFoundException();
        case 'wrong-password':
        case 'invalid-credential':
        case 'invalid-login-credentials':
          throw KeeperWrongPasswordException();
        default:
          rethrow;
      }
    }
  }

  // Nama Keeper dibaca dari displayName Auth
  // Firestore hanya dibaca bila displayName kosong
  Future<KeeperAccount> _loadAccount(User user) async {
    final email = _normalizeEmail(user.email ?? '');
    final displayName = user.displayName?.trim();
    if (displayName != null && displayName.isNotEmpty) {
      return KeeperAccount(id: user.uid, email: email, name: displayName);
    }

    final snapshot = await _timed(
      'loadProfile',
      () => _users.doc(user.uid).get(),
    );
    final stored = snapshot.data()?['keeperName'];
    final keeperName = stored is String ? stored.trim() : '';
    if (keeperName.isEmpty) throw KeeperProfileMissingException();

    unawaited(
      user.updateDisplayName(keeperName).catchError((Object error) {
        debugPrint('displayName gagal dipulihkan: $error');
      }),
    );
    return KeeperAccount(id: user.uid, email: email, name: keeperName);
  }

  void _syncProfileInBackground(KeeperAccount account) {
    unawaited(
      _users
          .doc(account.id)
          .set(
            {'email': account.email, 'keeperName': account.name},
            SetOptions(merge: true),
          )
          .catchError((Object error) {
        debugPrint('Sinkronisasi profil gagal: $error');
      }),
    );
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _timed(
        'sendPasswordResetEmail',
        () => _auth.sendPasswordResetEmail(email: _normalizeEmail(email)),
      );
    } on FirebaseAuthException catch (error) {
      if (error.code == 'user-not-found') {
        throw KeeperAccountNotFoundException();
      }
      rethrow;
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();
}
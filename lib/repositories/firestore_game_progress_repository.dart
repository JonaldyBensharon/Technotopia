import 'package:cloud_firestore/cloud_firestore.dart';

import 'game_progress_repository.dart';

// Menyimpan satu progres permainan aktif pada dokumen milik setiap akun
class FirestoreGameProgressRepository implements GameProgressRepository {
  FirestoreGameProgressRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  // Batas menunggu konfirmasi server atas satu penulisan progres
  static const Duration _writeAckTimeout = Duration(seconds: 8);

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _progress(String accountId) =>
      _firestore
          .collection('users')
          .doc(accountId)
          .collection('game_progress')
          .doc('current');

  @override
  Future<String?> read(String accountId) async {
    final snapshot = await _progress(accountId).get();
    if (!snapshot.exists) return null;

    final value = snapshot.data()?['stateJson'];
    if (value is! String || value.isEmpty) {
      throw const FormatException('Data progres Firestore tidak valid.');
    }
    return value;
  }

  @override
  Future<void> write(String accountId, String data) {
    final pending = _progress(accountId).set({
      'stateJson': data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return pending.timeout(_writeAckTimeout, onTimeout: () {});
  }

  @override
  Future<void> delete(String accountId) => _progress(accountId).delete();
}
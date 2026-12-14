import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/game_record.dart';
import 'game_record_repository.dart';

// Penyimpanan hasil permainan selesai pada koleksi global Firestore
class FirestoreGameRecordRepository implements GameRecordRepository {
  FirestoreGameRecordRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _records =>
      _firestore.collection('game_records');

  @override
  Future<void> save(GameRecord record) async {
    final reference = _records.doc(record.id);
    final data = record.toJson()
      ..['endedAt'] = Timestamp.fromDate(record.endedAt.toUtc());

    // ID permainan bersifat deterministik. Transaksi mencegah pemanggilan
    // penyimpanan berulang membuat atau menimpa catatan yang sama.
    await _firestore.runTransaction<void>((transaction) async {
      final existing = await transaction.get(reference);
      if (!existing.exists) {
        transaction.set(reference, data);
      }
    });
  }

  @override
  Future<List<GameRecord>> fetchAll() async {
    final snapshot = await _records.get();

    // Dokumen yang tidak valid dilewati agar satu catatan rusak tidak
    // menggagalkan seluruh statistik
    final records = <GameRecord>[];
    for (final document in snapshot.docs) {
      try {
        records.add(_fromDocument(document));
      } catch (error) {
        debugPrint('Catatan ${document.id} tidak valid dan diabaikan: $error');
      }
    }
    return records;
  }

  GameRecord _fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = Map<String, dynamic>.from(document.data());
    final endedAt = data['endedAt'];

    if (endedAt is Timestamp) {
      data['endedAt'] = endedAt.toDate().toUtc().toIso8601String();
    } else if (endedAt is! String) {
      throw FormatException(
        'Waktu selesai pada catatan ${document.id} tidak valid.',
      );
    }

    // ID dokumen menjadi sumber identitas catatan yang otoritatif.
    data['id'] = document.id;
    return GameRecord.fromJson(data);
  }
}
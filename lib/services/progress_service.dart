import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/hifz_status.dart';

/// Reads and writes memorization progress in Firestore:
/// users/{uid}/progress/{surahNumber} -> { status, updatedAt }
class ProgressService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _progress(String uid) =>
      _db.collection('users').doc(uid).collection('progress');

  /// Emits the full progress map every time anything changes.
  Stream<Map<int, HifzStatus>> watch(String uid) {
    return _progress(uid).snapshots().map((snapshot) {
      final result = <int, HifzStatus>{};
      for (final doc in snapshot.docs) {
        final status = HifzStatusX.fromName(doc.data()['status'] as String?);
        if (status != null) result[int.parse(doc.id)] = status;
      }
      return result;
    });
  }

  /// Saves a status, or removes it when status is null.
  Future<void> setStatus(String uid, int surahNumber, HifzStatus? status) {
    final doc = _progress(uid).doc('$surahNumber');
    if (status == null) return doc.delete();
    return doc.set({
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
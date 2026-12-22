import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/recitation.dart';
import '../models/mistake.dart';

class RecitationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _recitations =>
      _db.collection('recitations');

  Future<void> create(Recitation recitation) {
    return _recitations.add({
      ...recitation.toJson(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Recitations recorded by this user.
  Stream<List<Recitation>> watchMine(String uid) =>
      _watch(_recitations.where('userId', isEqualTo: uid));

  /// Recitations sent to this user for review.
  Stream<List<Recitation>> watchToReview(String uid) =>
      _watch(_recitations.where('partnerId', isEqualTo: uid));

  Stream<List<Recitation>> _watch(Query<Map<String, dynamic>> query) {
    return query.snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => Recitation.fromJson(doc.id, doc.data()))
          .toList();
      // Newest first. Sorting here avoids needing a Firestore index.
      final now = DateTime.now();
      list.sort((a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now));
      return list;
    });
  }
    CollectionReference<Map<String, dynamic>> _mistakes(String recitationId) =>
      _recitations.doc(recitationId).collection('mistakes');

  /// Emits the mistakes of a recitation, ordered by ayah.
  Stream<List<Mistake>> watchMistakes(String recitationId) {
    return _mistakes(recitationId).snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => Mistake.fromJson(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => a.ayahNumber.compareTo(b.ayahNumber));
      return list;
    });
  }

  Future<void> addMistake(String recitationId, Mistake mistake) {
    return _mistakes(recitationId).add(mistake.toJson());
  }

  Future<void> deleteMistake(String recitationId, String mistakeId) {
    return _mistakes(recitationId).doc(mistakeId).delete();
  }

  /// Marks the recitation as reviewed and stores the final mistake count.
  Future<void> finishReview(String recitationId) async {
    final snapshot = await _mistakes(recitationId).get();
    await _recitations.doc(recitationId).update({
      'status': 'reviewed',
      'mistakesCount': snapshot.size,
      'reviewedAt': FieldValue.serverTimestamp(),
    });
  }
}
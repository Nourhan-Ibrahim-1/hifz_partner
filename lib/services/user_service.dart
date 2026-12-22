import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';

/// Carries a user-friendly message about partner linking.
class PartnerFailure implements Exception {
  final String message;

  PartnerFailure(this.message);

  @override
  String toString() => message;
}

class UserService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  /// Emits the user profile every time it changes.
  Stream<AppUser?> watchUser(String uid) {
    return _users.doc(uid).snapshots().map(
          (snap) => snap.exists ? AppUser.fromJson(snap.id, snap.data()!) : null,
        );
  }

  /// Links two users as partners using the other user's invite code.
  Future<void> linkPartner(String myUid, String code) async {
    final normalized = code.trim().toUpperCase();

    final query = await _users
        .where('inviteCode', isEqualTo: normalized)
        .limit(1)
        .get();

    if (query.docs.isEmpty) {
      throw PartnerFailure('No user has this code.');
    }

    final partnerRef = query.docs.first.reference;
    if (partnerRef.id == myUid) {
      throw PartnerFailure("That's your own code.");
    }

    final myRef = _users.doc(myUid);

    // A transaction makes both updates succeed together or not at all
    await _db.runTransaction((tx) async {
      final mySnap = await tx.get(myRef);
      final partnerSnap = await tx.get(partnerRef);

      if (mySnap.data()?['partnerId'] != null) {
        throw PartnerFailure('You already have a partner.');
      }
      if (partnerSnap.data()?['partnerId'] != null) {
        throw PartnerFailure('This user already has a partner.');
      }

      tx.update(myRef, {'partnerId': partnerRef.id});
      tx.update(partnerRef, {'partnerId': myUid});
    });
  }

  /// Removes the partnership from both users.
  Future<void> unlinkPartner(String myUid, String partnerUid) {
    final batch = _db.batch();
    batch.update(_users.doc(myUid), {'partnerId': null});
    batch.update(_users.doc(partnerUid), {'partnerId': null});
    return batch.commit();
  }
}
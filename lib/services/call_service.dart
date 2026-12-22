import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore signaling for WebRTC calls:
/// calls/{id}                     caller, callee, offer, answer, status
/// calls/{id}/callerCandidates    ICE candidates from the caller
/// calls/{id}/calleeCandidates    ICE candidates from the callee
class CallService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _calls =>
      _db.collection('calls');

  Future<String> createCall({
    required String callerId,
    required String callerName,
    required String calleeId,
    required Map<String, dynamic> offer,
  }) async {
    final doc = await _calls.add({
      'callerId': callerId,
      'callerName': callerName,
      'calleeId': calleeId,
      'offer': offer,
      'status': 'ringing',
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  Future<Map<String, dynamic>?> getCall(String callId) async {
    final snap = await _calls.doc(callId).get();
    return snap.data();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchCall(String callId) =>
      _calls.doc(callId).snapshots();

  Future<void> answer(String callId, Map<String, dynamic> answer) {
    return _calls.doc(callId).update({'answer': answer, 'status': 'accepted'});
  }

  /// status: ringing, accepted, declined, missed or ended
  Future<void> setStatus(String callId, String status) {
    return _calls.doc(callId).update({'status': status});
  }

  Future<void> addCandidate(
    String callId,
    String collection,
    Map<String, dynamic> candidate,
  ) {
    return _calls.doc(callId).collection(collection).add(candidate);
  }

  /// Emits only the candidates that were newly added.
  Stream<List<Map<String, dynamic>>> watchNewCandidates(
    String callId,
    String collection,
  ) {
    return _calls.doc(callId).collection(collection).snapshots().map(
          (snapshot) => snapshot.docChanges
              .where((change) => change.type == DocumentChangeType.added)
              .map((change) => change.doc.data()!)
              .toList(),
        );
  }

  /// Calls that are ringing for this user right now.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchIncoming(String uid) {
    return _calls
        .where('calleeId', isEqualTo: uid)
        .where('status', isEqualTo: 'ringing')
        .snapshots();
  }
}
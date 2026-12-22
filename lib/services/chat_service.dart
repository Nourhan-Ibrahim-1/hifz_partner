import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/chat_message.dart';

class ChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Both partners get the same id, whoever opens the chat first.
  static String chatIdFor(String uidA, String uidB) {
    final ids = [uidA, uidB]..sort();
    return ids.join('_');
  }

  DocumentReference<Map<String, dynamic>> _chat(String chatId) =>
      _db.collection('chats').doc(chatId);

  CollectionReference<Map<String, dynamic>> _messages(String chatId) =>
      _chat(chatId).collection('messages');

  /// Emits all messages, oldest first, every time something changes.
  Stream<List<ChatMessage>> watchMessages(String chatId) {
    return _messages(chatId).snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => ChatMessage.fromJson(doc.id, doc.data()))
          .toList();
      // A message still being sent has no server time yet: keep it last
      final now = DateTime.now();
      list.sort((a, b) => (a.createdAt ?? now).compareTo(b.createdAt ?? now));
      return list;
    });
  }

  Future<void> sendMessage(String chatId, String senderId, String text) {
    return _messages(chatId).add({
      'senderId': senderId,
      'text': text,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Marks the partner's unread messages as read (read receipts).
  Future<void> markAsRead(String chatId, String myUid) async {
    final unread =
        await _messages(chatId).where('read', isEqualTo: false).get();

    final batch = _db.batch();
    var count = 0;
    for (final doc in unread.docs) {
      // Only messages sent by the partner can be marked as read by me
      if (doc.data()['senderId'] != myUid) {
        batch.update(doc.reference, {'read': true});
        count++;
      }
    }
    if (count > 0) await batch.commit();
  }

  /// Saves whether this user is currently typing.
  Future<void> setTyping(String chatId, String uid, bool isTyping) {
    return _chat(chatId).set(
      {
        'typing': {uid: isTyping},
      },
      SetOptions(merge: true),
    );
  }

  /// Emits true while the partner is typing.
  Stream<bool> watchPartnerTyping(String chatId, String partnerId) {
    return _chat(chatId).snapshots().map((snap) {
      final typing = snap.data()?['typing'] as Map<String, dynamic>?;
      return typing?[partnerId] == true;
    });
  }
}
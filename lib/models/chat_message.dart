import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  final String id;
  final String senderId;
  final String text;
  final bool read;
  final DateTime? createdAt;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.read,
    this.createdAt,
  });

  factory ChatMessage.fromJson(String id, Map<String, dynamic> json) {
    return ChatMessage(
      id: id,
      senderId: json['senderId'] as String,
      text: json['text'] as String? ?? '',
      read: json['read'] as bool? ?? false,
      // Null for a moment while the server timestamp is being written
      createdAt: (json['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
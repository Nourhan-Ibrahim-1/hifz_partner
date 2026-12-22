import 'package:cloud_firestore/cloud_firestore.dart';

class Recitation {
  final String id;
  final String userId;
  final String userName;
  final String? partnerId;
  final int surahNumber;
  final String surahName;
  final int fromAyah;
  final int toAyah;
  final String audioUrl;
  final int durationSeconds;
  final String status; // 'pending' or 'reviewed'
  final int mistakesCount;
  final DateTime? createdAt;

  Recitation({
    required this.id,
    required this.userId,
    required this.userName,
    required this.partnerId,
    required this.surahNumber,
    required this.surahName,
    required this.fromAyah,
    required this.toAyah,
    required this.audioUrl,
    required this.durationSeconds,
    this.status = 'pending',
    this.mistakesCount = 0,
    this.createdAt,
  });

  factory Recitation.fromJson(String id, Map<String, dynamic> json) {
    return Recitation(
      id: id,
      userId: json['userId'] as String,
      userName: json['userName'] as String? ?? '',
      partnerId: json['partnerId'] as String?,
      surahNumber: json['surahNumber'] as int,
      surahName: json['surahName'] as String? ?? '',
      fromAyah: json['fromAyah'] as int,
      toAyah: json['toAyah'] as int,
      audioUrl: json['audioUrl'] as String,
      durationSeconds: json['durationSeconds'] as int? ?? 0,
      status: json['status'] as String? ?? 'pending',
      mistakesCount: json['mistakesCount'] as int? ?? 0,
      // Null for a moment while the server timestamp is being written
      createdAt: (json['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'userName': userName,
        'partnerId': partnerId,
        'surahNumber': surahNumber,
        'surahName': surahName,
        'fromAyah': fromAyah,
        'toAyah': toAyah,
        'audioUrl': audioUrl,
        'durationSeconds': durationSeconds,
        'status': status,
        'mistakesCount': mistakesCount,
      };
}
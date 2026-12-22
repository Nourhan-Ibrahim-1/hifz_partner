import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/hifz_status.dart';
import '../services/progress_service.dart';

class ProgressProvider extends ChangeNotifier {
  final ProgressService _service = ProgressService();

  StreamSubscription<User?>? _authSub;
  StreamSubscription<Map<int, HifzStatus>>? _progressSub;
  Map<int, HifzStatus> _progress = {};
  String? _uid;

  ProgressProvider() {
    // Follow the logged-in user and listen to their progress
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      _progressSub?.cancel();
      _uid = user?.uid;
      _progress = {};
      notifyListeners();

      if (user != null) {
        _progressSub = _service.watch(user.uid).listen((data) {
          _progress = data;
          notifyListeners();
        });
      }
    });
  }

  HifzStatus? statusOf(int surahNumber) => _progress[surahNumber];

  int get memorizedCount =>
      _progress.values.where((s) => s == HifzStatus.memorized).length;

  int get learningCount =>
      _progress.values.where((s) => s == HifzStatus.learning).length;

  Future<void> setStatus(int surahNumber, HifzStatus? status) async {
    final uid = _uid;
    if (uid == null) return;
    await _service.setStatus(uid, surahNumber, status);
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _progressSub?.cancel();
    super.dispose();
  }
}
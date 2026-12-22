import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';
import '../services/notification_service.dart';

class AppAuthProvider extends ChangeNotifier {
  final AuthService _service = AuthService();

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<bool> signIn(String email, String password) {
    return _run(() => _service.signIn(email, password));
  }

  Future<bool> signUp(String name, String email, String password) {
    return _run(() => _service.signUp(name, email, password));
  }

  Future<void> signOut() async {
    // Stop this device from receiving the old user's notifications
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) await NotificationService.unregisterDevice(uid);
    await _service.signOut();
  }

  /// Runs an auth action while tracking loading and error state.
  Future<bool> _run(Future<void> Function() action) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await action();
      return true;
    } on AuthFailure catch (e) {
      _error = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
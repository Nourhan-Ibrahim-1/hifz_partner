import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/notification_service.dart';
import '../services/user_service.dart';

class ProfileProvider extends ChangeNotifier {
  final UserService _service = UserService();

  StreamSubscription<User?>? _authSub;
  StreamSubscription<AppUser?>? _meSub;
  StreamSubscription<AppUser?>? _partnerSub;

  AppUser? _me;
  AppUser? _partner;
  bool _isBusy = false;
  String? _error;

  AppUser? get me => _me;
  AppUser? get partner => _partner;
  bool get isBusy => _isBusy;
  String? get error => _error;

  ProfileProvider() {
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onAuthChanged);
  }

  void _onAuthChanged(User? user) {
    _meSub?.cancel();
    _partnerSub?.cancel();
    _me = null;
    _partner = null;
    notifyListeners();

    if (user == null) return;

    // Save this device's notification token for the logged-in user
    NotificationService.registerDevice(user.uid);

    _meSub = _service.watchUser(user.uid).listen((me) {
      final oldPartnerId = _me?.partnerId;
      _me = me;
      // Start or stop watching the partner when the link changes
      if (me?.partnerId != oldPartnerId) _watchPartner(me?.partnerId);
      notifyListeners();
    });
  }

  void _watchPartner(String? partnerId) {
    _partnerSub?.cancel();
    _partner = null;
    if (partnerId == null) return;

    _partnerSub = _service.watchUser(partnerId).listen((partner) {
      _partner = partner;
      notifyListeners();
    });
  }

  Future<bool> linkPartner(String code) async {
    final me = _me;
    if (me == null) return false;

    _isBusy = true;
    _error = null;
    notifyListeners();

    try {
      await _service.linkPartner(me.uid, code);
      return true;
    } on PartnerFailure catch (e) {
      _error = e.message;
      return false;
    } catch (_) {
      _error = 'Something went wrong. Check your connection.';
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> unlinkPartner() async {
    final me = _me;
    final partnerId = me?.partnerId;
    if (me == null || partnerId == null) return;
    await _service.unlinkPartner(me.uid, partnerId);
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _meSub?.cancel();
    _partnerSub?.cancel();
    super.dispose();
  }
}
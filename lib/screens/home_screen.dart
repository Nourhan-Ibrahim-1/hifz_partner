import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/call_service.dart';
import 'incoming_call_screen.dart';
import 'profile_screen.dart';
import 'reviews_screen.dart';
import 'surahs_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final CallService _callService = CallService();
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _callSub;

  // Calls we already showed, so the same call never opens twice
  final Set<String> _shownCalls = {};
  bool _incomingOpen = false;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _listenForCalls();
  }

  void _listenForCalls() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      debugPrint('CALL no signed-in user, not listening');
      return;
    }
    final String uid = user.uid;
    debugPrint('CALL listening for incoming calls, uid: $uid');

    _callSub = _callService.watchIncoming(uid).listen(
      (snapshot) {
        debugPrint('CALL snapshot: ${snapshot.docs.length} ringing');

        for (final change in snapshot.docChanges) {
          if (change.type != DocumentChangeType.added) continue;

          final doc = change.doc;
          final Map<String, dynamic> data = doc.data() ?? {};
          debugPrint('CALL incoming ${doc.id}');

          // Skip only very old calls (tolerant to small clock differences)
          final createdAt = data['createdAt'];
          if (createdAt is Timestamp) {
            final int ageMinutes =
                DateTime.now().difference(createdAt.toDate()).inMinutes.abs();
            if (ageMinutes > 10) {
              debugPrint('CALL ignored ${doc.id}: too old');
              continue;
            }
          }

          if (_shownCalls.contains(doc.id) || _incomingOpen) {
            debugPrint('CALL ignored ${doc.id}: already shown');
            continue;
          }

          final callerName = data['callerName'];
          _openIncoming(
            doc.id,
            callerName is String ? callerName : 'Partner',
          );
        }
      },
      onError: (Object e) {
        debugPrint('CALL listener error: $e');
      },
    );
  }

  Future<void> _openIncoming(String callId, String callerName) async {
    if (!mounted) return;
    _shownCalls.add(callId);
    _incomingOpen = true;
    debugPrint('CALL opening incoming screen for $callId');

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => IncomingCallScreen(
          callId: callId,
          callerName: callerName,
        ),
      ),
    );

    _incomingOpen = false;
  }

  @override
  void dispose() {
    _callSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          SurahsScreen(),
          ReviewsScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Surahs',
          ),
          NavigationDestination(
            icon: Icon(Icons.rate_review_outlined),
            selectedIcon: Icon(Icons.rate_review),
            label: 'Reviews',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
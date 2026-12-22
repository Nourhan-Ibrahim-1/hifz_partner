import 'dart:async';

import 'package:flutter/material.dart';

import '../services/call_service.dart';
import 'call_screen.dart';

class IncomingCallScreen extends StatefulWidget {
  final String callId;
  final String callerName;

  const IncomingCallScreen({
    super.key,
    required this.callId,
    required this.callerName,
  });

  @override
  State<IncomingCallScreen> createState() => _IncomingCallScreenState();
}

class _IncomingCallScreenState extends State<IncomingCallScreen> {
  final CallService _service = CallService();
  StreamSubscription<dynamic>? _sub;
  bool _handled = false;

  @override
  void initState() {
    super.initState();
    // Close this screen if the caller hangs up before we answer
    _sub = _service.watchCall(widget.callId).listen((snap) {
      final status = snap.data()?['status'];
      if (status != 'ringing' && !_handled && mounted) {
        _handled = true;
        Navigator.pop(context);
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _decline() async {
    _handled = true;
    await _service.setStatus(widget.callId, 'declined');
    if (mounted) Navigator.pop(context);
  }

  void _accept() {
    _handled = true;
    _sub?.cancel();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => CallScreen(
          partnerName: widget.callerName,
          begin: (session) => session.answerCall(widget.callId),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.callerName;
    return Scaffold(
      backgroundColor: Colors.teal.shade900,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.videocam, color: Colors.white70, size: 48),
              const SizedBox(height: 8),
              const Text(
                'Incoming video call',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 24),
              CircleAvatar(
                radius: 48,
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: const TextStyle(fontSize: 36),
                ),
              ),
              const SizedBox(height: 16),
              Text(name, style: const TextStyle(color: Colors.white, fontSize: 26)),
              const SizedBox(height: 48),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  FloatingActionButton(
                    heroTag: 'decline',
                    backgroundColor: Colors.red,
                    onPressed: _decline,
                    child: const Icon(Icons.call_end, color: Colors.white),
                  ),
                  FloatingActionButton(
                    heroTag: 'accept',
                    backgroundColor: Colors.green,
                    onPressed: _accept,
                    child: const Icon(Icons.videocam, color: Colors.white),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
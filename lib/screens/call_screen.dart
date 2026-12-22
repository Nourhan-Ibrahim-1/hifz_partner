import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../providers/call_session.dart';

class CallScreen extends StatefulWidget {
  final String partnerName;

  /// Starts the call (as caller) or joins it (as callee).
  final Future<void> Function(CallSession session) begin;

  const CallScreen({
    super.key,
    required this.partnerName,
    required this.begin,
  });

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  final CallSession _session = CallSession();
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _session.addListener(_onSessionChanged);
    widget.begin(_session);
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionChanged);
    _session.dispose();
    super.dispose();
  }

  /// Closes the screen when the call ends from either side.
  void _onSessionChanged() {
    if (_session.state != CallState.ended || _closing || !mounted) return;
    _closing = true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_session.endReason ?? 'Call ended')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _session,
      builder: (context, _) {
        final s = _session;
        return Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Stack(
              children: [
                // Partner video, or a waiting view
                Positioned.fill(
                  child: s.state == CallState.connected
                      ? RTCVideoView(
                          s.remoteRenderer,
                          objectFit: RTCVideoViewObjectFit
                              .RTCVideoViewObjectFitCover,
                        )
                      : _buildWaiting(s),
                ),

                // My video in a small corner window
                Positioned(
                  top: 16,
                  right: 16,
                  width: 110,
                  height: 160,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      color: Colors.white12,
                      child: s.cameraOn
                          ? RTCVideoView(
                              s.localRenderer,
                              mirror: true,
                              objectFit: RTCVideoViewObjectFit
                                  .RTCVideoViewObjectFitCover,
                            )
                          : const Center(
                              child: Icon(Icons.videocam_off, color: Colors.white),
                            ),
                    ),
                  ),
                ),

                // Controls
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 24,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _roundButton(
                        icon: s.micOn ? Icons.mic : Icons.mic_off,
                        onTap: s.toggleMic,
                      ),
                      _roundButton(
                        icon: s.cameraOn ? Icons.videocam : Icons.videocam_off,
                        onTap: s.toggleCamera,
                      ),
                      _roundButton(
                        icon: Icons.cameraswitch,
                        onTap: s.switchCamera,
                      ),
                      _roundButton(
                        icon: Icons.call_end,
                        color: Colors.red,
                        onTap: () => s.hangUp(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildWaiting(CallSession s) {
    final name = widget.partnerName;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 48,
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: const TextStyle(fontSize: 36),
            ),
          ),
          const SizedBox(height: 16),
          Text(name, style: const TextStyle(color: Colors.white, fontSize: 24)),
          const SizedBox(height: 8),
          Text(
            s.state == CallState.ringing ? 'Ringing…' : 'Connecting…',
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _roundButton({
    required IconData icon,
    required VoidCallback onTap,
    Color? color,
  }) {
    return Material(
      color: color ?? Colors.white24,
      shape: const CircleBorder(),
      child: IconButton(
        iconSize: 30,
        color: Colors.white,
        icon: Icon(icon),
        onPressed: onTap,
      ),
    );
  }
}
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../services/call_service.dart';

enum CallState { connecting, ringing, connected, ended }

/// Holds one video call: camera, microphone, peer connection and signaling.
class CallSession extends ChangeNotifier {
  final CallService _service = CallService();
  final RTCVideoRenderer localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer remoteRenderer = RTCVideoRenderer();

  // Free Google STUN servers help each phone discover its public address
  static const Map<String, dynamic> _config = {
    'iceServers': [
      {
        'urls': [
          'stun:stun.l.google.com:19302',
          'stun:stun1.l.google.com:19302',
        ],
      },
    ],
  };

  RTCPeerConnection? _pc;
  MediaStream? _localStream;
  String? _callId;

  final List<StreamSubscription<dynamic>> _subs = [];
  final List<RTCIceCandidate> _pendingLocal = [];
  final List<RTCIceCandidate> _pendingRemote = [];
  bool _remoteDescriptionSet = false;
  Timer? _ringTimeout;
  bool _ended = false;
  bool _disposed = false;

  CallState _state = CallState.connecting;
  bool _micOn = true;
  bool _cameraOn = true;
  String? _endReason;

  CallState get state => _state;
  bool get micOn => _micOn;
  bool get cameraOn => _cameraOn;
  String? get endReason => _endReason;

  /// Opens camera and microphone and creates the peer connection.
  Future<void> _setUpMedia() async {
    await localRenderer.initialize();
    await remoteRenderer.initialize();

    // Asks for camera and microphone permission the first time
    _localStream = await navigator.mediaDevices.getUserMedia({
      'audio': true,
      'video': {'facingMode': 'user'},
    });
    localRenderer.srcObject = _localStream;

    _pc = await createPeerConnection(_config);
    for (final track in _localStream!.getTracks()) {
      await _pc!.addTrack(track, _localStream!);
    }

    // The partner's video and audio arrive here
    _pc!.onTrack = (event) {
      if (_ended || _disposed || event.streams.isEmpty) return;
      remoteRenderer.srcObject = event.streams.first;
      Helper.setSpeakerphoneOn(true);
      _setState(CallState.connected);
    };

    _pc!.onConnectionState = (connectionState) {
      if (connectionState ==
          RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        hangUp(reason: 'Connection lost');
      }
    };
  }

  /// Candidates can arrive before the remote description; they wait in a queue.
  Future<void> _addRemoteCandidate(Map<String, dynamic> data) async {
    final candidate = RTCIceCandidate(
      data['candidate'] as String?,
      data['sdpMid'] as String?,
      data['sdpMLineIndex'] as int?,
    );
    if (_remoteDescriptionSet) {
      await _pc?.addCandidate(candidate);
    } else {
      _pendingRemote.add(candidate);
    }
  }

  Future<void> _setRemoteDescription(Map<String, dynamic> description) async {
    await _pc!.setRemoteDescription(
      RTCSessionDescription(
        description['sdp'] as String?,
        description['type'] as String?,
      ),
    );
    _remoteDescriptionSet = true;
    for (final candidate in _pendingRemote) {
      await _pc!.addCandidate(candidate);
    }
    _pendingRemote.clear();
  }

  /// Caller side: creates the offer and waits for the partner to answer.
  Future<void> startCall({
    required String myUid,
    required String myName,
    required String partnerUid,
  }) async {
    try {
      await _setUpMedia();

      // Candidates found before the call document exists wait in a queue
      _pc!.onIceCandidate = (candidate) {
        final id = _callId;
        if (id == null) {
          _pendingLocal.add(candidate);
        } else {
          _service.addCandidate(id, 'callerCandidates', candidate.toMap());
        }
      };

      final offer = await _pc!.createOffer();
      await _pc!.setLocalDescription(offer);

      final id = await _service.createCall(
        callerId: myUid,
        callerName: myName,
        calleeId: partnerUid,
        offer: {'sdp': offer.sdp, 'type': offer.type},
      );
      _callId = id;

      for (final candidate in _pendingLocal) {
        await _service.addCandidate(id, 'callerCandidates', candidate.toMap());
      }
      _pendingLocal.clear();
      _setState(CallState.ringing);

      _subs.add(_service.watchCall(id).listen((snap) async {
        final data = snap.data();
        if (data == null) return;

        final answer = data['answer'];
        if (answer != null && !_remoteDescriptionSet) {
          _ringTimeout?.cancel();
          await _setRemoteDescription(Map<String, dynamic>.from(answer as Map));
        }

        switch (data['status']) {
          case 'declined':
            _end('Call declined');
          case 'ended':
            _end('Call ended');
          case 'missed':
            _end('No answer');
        }
      }));

      _subs.add(
        _service.watchNewCandidates(id, 'calleeCandidates').listen((list) {
          for (final candidate in list) {
            _addRemoteCandidate(candidate);
          }
        }),
      );

      // Stop ringing after 30 seconds without an answer
      _ringTimeout = Timer(const Duration(seconds: 30), () {
        if (_state == CallState.ringing) {
          _service.setStatus(id, 'missed');
          _end('No answer');
        }
      });
    } catch (_) {
      _end('Could not start the call');
    }
  }

  /// Callee side: reads the offer, sends back an answer.
  Future<void> answerCall(String callId) async {
    _callId = callId;
    try {
      final data = await _service.getCall(callId);
      if (data == null || data['status'] != 'ringing') {
        _end('This call has ended');
        return;
      }

      await _setUpMedia();
      _pc!.onIceCandidate = (candidate) {
        _service.addCandidate(callId, 'calleeCandidates', candidate.toMap());
      };

      _subs.add(
        _service.watchNewCandidates(callId, 'callerCandidates').listen((list) {
          for (final candidate in list) {
            _addRemoteCandidate(candidate);
          }
        }),
      );

      await _setRemoteDescription(
        Map<String, dynamic>.from(data['offer'] as Map),
      );

      final answer = await _pc!.createAnswer();
      await _pc!.setLocalDescription(answer);
      await _service.answer(callId, {'sdp': answer.sdp, 'type': answer.type});

      _subs.add(_service.watchCall(callId).listen((snap) {
        if (snap.data()?['status'] == 'ended') _end('Call ended');
      }));
    } catch (_) {
      _end('Could not join the call');
    }
  }

  /// Ends the call for both sides.
  Future<void> hangUp({String reason = 'Call ended'}) async {
    if (_ended) return;
    final id = _callId;
    if (id != null) {
      try {
        await _service.setStatus(id, 'ended');
      } catch (_) {
        // Still end locally if the network is down
      }
    }
    _end(reason);
  }

  /// Releases camera, microphone and connection.
  void _end(String reason) {
    if (_ended) return;
    _ended = true;
    _endReason = reason;
    _ringTimeout?.cancel();

    for (final sub in _subs) {
      sub.cancel();
    }
    _subs.clear();

    for (final track in _localStream?.getTracks() ?? <MediaStreamTrack>[]) {
      track.stop();
    }
    _localStream?.dispose();
    _pc?.close();
    _pc = null;

    _setState(CallState.ended);
  }

  void toggleMic() {
    _micOn = !_micOn;
    for (final track in _localStream?.getAudioTracks() ?? <MediaStreamTrack>[]) {
      track.enabled = _micOn;
    }
    if (!_disposed) notifyListeners();
  }

  void toggleCamera() {
    _cameraOn = !_cameraOn;
    for (final track in _localStream?.getVideoTracks() ?? <MediaStreamTrack>[]) {
      track.enabled = _cameraOn;
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> switchCamera() async {
    final tracks = _localStream?.getVideoTracks() ?? [];
    if (tracks.isEmpty) return;
    await Helper.switchCamera(tracks.first);
  }

  void _setState(CallState state) {
    _state = state;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    // Leaving the screen always ends the call
    unawaited(hangUp());
    localRenderer.dispose();
    remoteRenderer.dispose();
    super.dispose();
  }
}
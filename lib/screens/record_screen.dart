import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';

import '../models/recitation.dart';
import '../models/surah.dart';
import '../providers/profile_provider.dart';
import '../services/cloudinary_service.dart';
import '../services/notification_service.dart';
import '../services/recitation_service.dart';

class RecordScreen extends StatefulWidget {
  final Surah surah;

  const RecordScreen({super.key, required this.surah});

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen> {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();

  late int _fromAyah;
  late int _toAyah;
  bool _isRecording = false;
  bool _isUploading = false;
  String? _recordedPath;
  int _seconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fromAyah = 1;
    // Default range: the first 7 ayahs, or fewer for short surahs
    _toAyah = widget.surah.numberOfAyahs < 7 ? widget.surah.numberOfAyahs : 7;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _recorder.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    // Asks for microphone permission the first time
    if (!await _recorder.hasPermission()) {
      _showMessage('Microphone permission is required.');
      return;
    }

    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/recitation_${DateTime.now().millisecondsSinceEpoch}.m4a';

    await _player.stop();
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 64000),
      path: path,
    );

    setState(() {
      _isRecording = true;
      _recordedPath = null;
      _seconds = 0;
    });
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() => _seconds++),
    );
  }

  Future<void> _stopRecording() async {
    _timer?.cancel();
    final path = await _recorder.stop();
    setState(() {
      _isRecording = false;
      _recordedPath = path;
    });
  }

  Future<void> _playPreview() async {
    final path = _recordedPath;
    if (path == null) return;
    await _player.setFilePath(path);
    unawaited(_player.play());
  }

  Future<void> _send() async {
    final path = _recordedPath;
    final me = context.read<ProfileProvider>().me;
    if (path == null || me == null) return;

    setState(() => _isUploading = true);
    try {
      final url = await CloudinaryService().uploadAudio(File(path));

      await RecitationService().create(
        Recitation(
          id: '',
          userId: me.uid,
          userName: me.name,
          partnerId: me.partnerId,
          surahNumber: widget.surah.number,
          surahName: widget.surah.englishName,
          fromAyah: _fromAyah,
          toAyah: _toAyah,
          audioUrl: url,
          durationSeconds: _seconds,
        ),
      );

      // Notify the partner without waiting for it
      unawaited(
        NotificationService.notifyPartner(
          type: 'recitation',
          surahName: widget.surah.englishName,
        ),
      );

      if (!mounted) return;
      _showMessage('Recitation sent to your partner ✅');
      Navigator.pop(context);
    } on UploadException catch (e) {
      _showMessage(e.message);
    } catch (_) {
      _showMessage('Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String get _timeText {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final ayahNumbers = List.generate(widget.surah.numberOfAyahs, (i) => i + 1);

    return Scaffold(
      appBar: AppBar(title: Text('Recite ${widget.surah.englishName}')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Ayah range pickers
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _fromAyah,
                        decoration: const InputDecoration(
                          labelText: 'From ayah',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          for (final n in ayahNumbers)
                            DropdownMenuItem(value: n, child: Text('$n')),
                        ],
                        onChanged: _isRecording
                            ? null
                            : (value) => setState(() {
                                  _fromAyah = value!;
                                  if (_toAyah < _fromAyah) _toAyah = _fromAyah;
                                }),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        // Key forces a rebuild when "from" pushes "to" forward
                        key: ValueKey('to-$_fromAyah-$_toAyah'),
                        initialValue: _toAyah,
                        decoration: const InputDecoration(
                          labelText: 'To ayah',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          for (final n in ayahNumbers.where((n) => n >= _fromAyah))
                            DropdownMenuItem(value: n, child: Text('$n')),
                        ],
                        onChanged: _isRecording
                            ? null
                            : (value) => setState(() => _toAyah = value!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 40),

                // Big record button that changes color while recording
                Center(
                  child: GestureDetector(
                    onTap: _isUploading
                        ? null
                        : (_isRecording ? _stopRecording : _startRecording),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isRecording ? Colors.red : colors.primary,
                        boxShadow: [
                          BoxShadow(
                            color: (_isRecording ? Colors.red : colors.primary)
                                .withValues(alpha: 0.4),
                            blurRadius: _isRecording ? 30 : 10,
                          ),
                        ],
                      ),
                      child: Icon(
                        _isRecording ? Icons.stop : Icons.mic,
                        color: Colors.white,
                        size: 56,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _isRecording ? 'Recording… $_timeText' : 'Tap to record',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 32),

                // Preview and send, shown after a recording exists
                if (_recordedPath != null) ...[
                  OutlinedButton.icon(
                    onPressed: _isUploading ? null : _playPreview,
                    icon: const Icon(Icons.play_arrow),
                    label: Text('Listen to your recording ($_timeText)'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _isUploading ? null : _send,
                    icon: _isUploading
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                    label: Text(_isUploading ? 'Uploading…' : 'Send to partner'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
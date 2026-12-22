import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../models/ayah.dart';
import '../models/mistake.dart';
import '../models/recitation.dart';
import '../services/notification_service.dart';
import '../services/quran_api_service.dart';
import '../services/recitation_service.dart';
import '../widgets/error_view.dart';

class ReviewScreen extends StatefulWidget {
  final Recitation recitation;

  /// True for the partner who reviews; false for the reciter (read-only).
  final bool isReviewer;

  const ReviewScreen({
    super.key,
    required this.recitation,
    required this.isReviewer,
  });

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final QuranApiService _api = QuranApiService();
  final RecitationService _service = RecitationService();
  final AudioPlayer _player = AudioPlayer();

  late Future<List<Ayah>> _ayahsFuture;
  late final Stream<List<Mistake>> _mistakes;
  String? _playingKey; // 'recording' or 'ayah-<number>'
  bool _isFinishing = false;

  Recitation get _r => widget.recitation;

  @override
  void initState() {
    super.initState();
    _ayahsFuture = _loadAyahs();
    _mistakes = _service.watchMistakes(_r.id);
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  /// Loads only the ayahs that were recited, from the Quran API.
  Future<List<Ayah>> _loadAyahs() async {
    final detail = await _api.getSurahDetail(_r.surahNumber);
    return detail.ayahs
        .where((a) =>
            a.numberInSurah >= _r.fromAyah && a.numberInSurah <= _r.toAyah)
        .toList();
  }

  /// Plays a URL, or stops it if it is already playing.
  Future<void> _togglePlay(String key, String url) async {
    if (_playingKey == key) {
      await _player.stop();
      setState(() => _playingKey = null);
      return;
    }

    setState(() => _playingKey = key);
    try {
      await _player.setUrl(url);
      unawaited(_player.play());
      await _player.processingStateStream.firstWhere(
        (state) =>
            state == ProcessingState.completed ||
            state == ProcessingState.idle,
      );
    } catch (_) {
      _showMessage('Could not play audio. Check your connection.');
    }
    if (mounted && _playingKey == key) setState(() => _playingKey = null);
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _addMistake(Ayah ayah) async {
    var selectedType = MistakeType.forgot;
    final noteController = TextEditingController();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          // Moves the sheet above the keyboard
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            16 + MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Mistake in ayah ${ayah.numberInSurah}',
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final type in MistakeType.values)
                    ChoiceChip(
                      label: Text(type.label),
                      selected: selectedType == type,
                      onSelected: (_) =>
                          setSheetState(() => selectedType = type),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.pop(sheetContext, true),
                child: const Text('Save mistake'),
              ),
            ],
          ),
        ),
      ),
    );

    if (saved != true) return;
    try {
      await _service.addMistake(
        _r.id,
        Mistake(
          id: '',
          ayahNumber: ayah.number,
          numberInSurah: ayah.numberInSurah,
          type: selectedType,
          note: noteController.text.trim(),
        ),
      );
    } catch (_) {
      _showMessage('Could not save the mistake.');
    }
  }

  Future<void> _finishReview() async {
    setState(() => _isFinishing = true);
    try {
      await _service.finishReview(_r.id);

      // Tell the reciter that the review is ready
      unawaited(
        NotificationService.notifyPartner(
          type: 'review',
          surahName: _r.surahName,
        ),
      );

      _showMessage('Review sent ✅');
      if (mounted) Navigator.pop(context);
    } catch (_) {
      _showMessage('Could not finish the review.');
    } finally {
      if (mounted) setState(() => _isFinishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${_r.surahName} • ${_r.fromAyah}-${_r.toAyah}'),
      ),
      floatingActionButton: widget.isReviewer
          ? FloatingActionButton.extended(
              onPressed: _isFinishing ? null : _finishReview,
              icon: const Icon(Icons.done_all),
              label: const Text('Finish review'),
            )
          : null,
      body: FutureBuilder<List<Ayah>>(
        future: _ayahsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            return ErrorView(
              type: error is ApiException ? error.type : ApiErrorType.server,
              message: error is ApiException
                  ? error.message
                  : 'Something went wrong',
              onRetry: () => setState(() => _ayahsFuture = _loadAyahs()),
            );
          }
          return _buildContent(snapshot.data!);
        },
      ),
    );
  }

  Widget _buildContent(List<Ayah> ayahs) {
    return StreamBuilder<List<Mistake>>(
      stream: _mistakes,
      builder: (context, snapshot) {
        final mistakes = snapshot.data ?? [];
        final colors = Theme.of(context).colorScheme;

        return ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
          children: [
            // Recording player
            Card(
              child: ListTile(
                leading: const Icon(Icons.record_voice_over),
                title: Text('Recited by ${_r.userName}'),
                subtitle: Text(
                  '${_r.durationSeconds}s • ${mistakes.length} mistakes marked',
                ),
                trailing: IconButton(
                  iconSize: 40,
                  icon: Icon(
                    _playingKey == 'recording'
                        ? Icons.stop_circle
                        : Icons.play_circle,
                  ),
                  onPressed: () => _togglePlay('recording', _r.audioUrl),
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Ayahs with their mistakes
            for (final ayah in ayahs)
              _buildAyahCard(
                ayah,
                mistakes.where((m) => m.ayahNumber == ayah.number).toList(),
                colors,
              ),
          ],
        );
      },
    );
  }

  Widget _buildAyahCard(
    Ayah ayah,
    List<Mistake> ayahMistakes,
    ColorScheme colors,
  ) {
    final hasMistakes = ayahMistakes.isNotEmpty;
    final key = 'ayah-${ayah.number}';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: hasMistakes ? colors.errorContainer : colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            ayah.text,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 22, height: 1.8),
          ),
          if (hasMistakes) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final m in ayahMistakes)
                  InputChip(
                    label: Text(
                      m.note.isEmpty ? m.type.label : '${m.type.label}: ${m.note}',
                    ),
                    // Only the reviewer can remove a mistake
                    onDeleted: widget.isReviewer
                        ? () => _service.deleteMistake(_r.id, m.id)
                        : null,
                  ),
              ],
            ),
          ],
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                child: Text(
                  '${ayah.numberInSurah}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Listen to correct recitation',
                icon: Icon(
                  _playingKey == key ? Icons.stop_circle : Icons.volume_up,
                ),
                onPressed: () => _togglePlay(key, ayah.audioUrl),
              ),
              if (widget.isReviewer)
                IconButton(
                  tooltip: 'Mark a mistake',
                  icon: const Icon(Icons.flag_outlined),
                  color: colors.error,
                  onPressed: () => _addMistake(ayah),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
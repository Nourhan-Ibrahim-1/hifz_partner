import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../models/recitation.dart';
import '../services/recitation_service.dart';
import 'review_screen.dart';

class ReviewsScreen extends StatefulWidget {
  const ReviewsScreen({super.key});

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  final RecitationService _service = RecitationService();
  final AudioPlayer _player = AudioPlayer();

  late final String _uid;
  late final Stream<List<Recitation>> _mine;
  late final Stream<List<Recitation>> _toReview;
  String? _playingId;

  @override
  void initState() {
    super.initState();
    // Streams are created once so the lists don't reload on every rebuild
    _uid = FirebaseAuth.instance.currentUser!.uid;
    _mine = _service.watchMine(_uid);
    _toReview = _service.watchToReview(_uid);
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlay(Recitation recitation) async {
    if (_playingId == recitation.id) {
      await _player.stop();
      setState(() => _playingId = null);
      return;
    }

    setState(() => _playingId = recitation.id);
    try {
      await _player.setUrl(recitation.audioUrl);
      unawaited(_player.play());
      await _player.processingStateStream.firstWhere(
        (state) =>
            state == ProcessingState.completed ||
            state == ProcessingState.idle,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not play this recording.')),
        );
      }
    }

    if (mounted && _playingId == recitation.id) {
      setState(() => _playingId = null);
    }
  }

  Future<void> _openReview(Recitation recitation) async {
    // Stop the list player before opening the review screen
    await _player.stop();
    if (!mounted) return;
    setState(() => _playingId = null);

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReviewScreen(
          recitation: recitation,
          isReviewer: recitation.partnerId == _uid,
        ),
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Just now';
    final minute = date.minute.toString().padLeft(2, '0');
    return '${date.day}/${date.month}  ${date.hour}:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Reviews'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'My recitations'),
              Tab(text: 'To review'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildList(_mine, 'You have not recorded any recitation yet.'),
            _buildList(_toReview, 'No recitations from your partner yet.'),
          ],
        ),
      ),
    );
  }

  Widget _buildList(Stream<List<Recitation>> stream, String emptyText) {
    return StreamBuilder<List<Recitation>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Could not load recitations.'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final recitations = snapshot.data!;
        if (recitations.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.mic_none, size: 64, color: Colors.grey),
                  const SizedBox(height: 12),
                  Text(emptyText, textAlign: TextAlign.center),
                ],
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: recitations.length,
          itemBuilder: (context, index) {
            final r = recitations[index];
            final isReviewed = r.status == 'reviewed';

            return Card(
              child: ListTile(
                leading: CircleAvatar(child: Text('${r.surahNumber}')),
                title: Text('${r.surahName} • Ayahs ${r.fromAyah}-${r.toAyah}'),
                subtitle: Text(
                  '${r.userName} • ${_formatDate(r.createdAt)}\n'
                  '${isReviewed ? '✅ Reviewed • ${r.mistakesCount} mistakes' : '⏳ Pending review'}',
                ),
                isThreeLine: true,
                onTap: () => _openReview(r),
                trailing: IconButton(
                  iconSize: 36,
                  icon: Icon(
                    _playingId == r.id ? Icons.stop_circle : Icons.play_circle,
                  ),
                  onPressed: () => _togglePlay(r),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/hifz_status.dart';
import '../models/surah.dart';
import '../providers/profile_provider.dart';
import '../providers/progress_provider.dart';
import '../providers/quran_provider.dart';
import '../providers/surah_reader_provider.dart';
import '../widgets/ayah_tile.dart';
import '../widgets/error_view.dart';
import 'record_screen.dart';

class SurahReaderScreen extends StatelessWidget {
  final Surah surah;

  const SurahReaderScreen({super.key, required this.surah});

  @override
  Widget build(BuildContext context) {
    // Each opened surah gets its own provider, disposed when the screen closes
    return ChangeNotifierProvider(
      create: (_) => SurahReaderProvider(surah.number)..load(),
      child: _ReaderView(surah: surah),
    );
  }
}

class _ReaderView extends StatelessWidget {
  final Surah surah;

  const _ReaderView({required this.surah});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SurahReaderProvider>();
    final status = context.watch<ProgressProvider>().statusOf(surah.number);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Same tag as the list avatar, so it flies between the screens
            Hero(
              tag: 'surah-${surah.number}',
              child: Material(
                type: MaterialType.transparency,
                child: CircleAvatar(
                  radius: 16,
                  child: Text(
                    '${surah.number}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(surah.englishName, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          // A null value would count as "menu dismissed", so 'clear' is used
          PopupMenuButton<String>(
            tooltip: 'Memorization status',
            icon: Icon(
              switch (status) {
                HifzStatus.memorized => Icons.check_circle,
                HifzStatus.learning => Icons.menu_book,
                null => Icons.bookmark_border,
              },
            ),
            onSelected: (value) => context.read<ProgressProvider>().setStatus(
                  surah.number,
                  value == 'clear' ? null : HifzStatusX.fromName(value),
                ),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: HifzStatus.learning.name,
                child: const Text('📖 Learning'),
              ),
              PopupMenuItem(
                value: HifzStatus.memorized.name,
                child: const Text('✅ Memorized'),
              ),
              const PopupMenuItem(
                value: 'clear',
                child: Text('Clear status'),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(surah.name, style: const TextStyle(fontSize: 18)),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.mic),
        label: const Text('Recite'),
        onPressed: () {
          final me = context.read<ProfileProvider>().me;
          if (me?.partnerId == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Link a partner from your Profile first.'),
              ),
            );
            return;
          }
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => RecordScreen(surah: surah)),
          );
        },
      ),
      body: switch (provider.state) {
        LoadState.idle ||
        LoadState.loading =>
          const Center(child: CircularProgressIndicator()),
        LoadState.error => ErrorView(
            type: provider.error!.type,
            message: provider.error!.message,
            onRetry: provider.load,
          ),
        LoadState.loaded => _buildAyahList(context, provider),
      },
    );
  }

  Widget _buildAyahList(BuildContext context, SurahReaderProvider provider) {
    final ayahs = provider.surah!.ayahs;
    // Al-Fatiha already has the Basmala as ayah 1; At-Tawbah has none
    final showBasmala = surah.number != 1 && surah.number != 9;

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: ayahs.length + (showBasmala ? 1 : 0),
      itemBuilder: (context, index) {
        if (showBasmala && index == 0) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: TextStyle(fontSize: 24),
            ),
          );
        }

        final ayah = ayahs[showBasmala ? index - 1 : index];
        return AyahTile(
          ayah: ayah,
          isPlaying: provider.playingAyah == ayah.numberInSurah,
          onPlay: () async {
            final ok = await provider.playAyah(ayah);
            if (!ok && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Could not play audio. Check your connection.'),
                ),
              );
            }
          },
        );
      },
    );
  }
}
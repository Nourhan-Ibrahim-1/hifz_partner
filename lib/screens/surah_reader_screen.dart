import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/surah.dart';
import '../providers/quran_provider.dart';
import '../providers/surah_reader_provider.dart';
import '../widgets/ayah_tile.dart';
import '../widgets/error_view.dart';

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

    return Scaffold(
      appBar: AppBar(
        title: Text(surah.englishName),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(surah.name, style: const TextStyle(fontSize: 18)),
            ),
          ),
        ],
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
        LoadState.loaded => ListView.builder(
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: provider.surah!.ayahs.length,
            itemBuilder: (context, index) {
              final ayah = provider.surah!.ayahs[index];
              return AyahTile(
                ayah: ayah,
                isPlaying: provider.playingAyah == ayah.numberInSurah,
                onPlay: () async {
                  final ok = await provider.playAyah(ayah);
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Could not play audio. Check your connection.',
                        ),
                      ),
                    );
                  }
                },
              );
            },
          ),
      },
    );
  }
}
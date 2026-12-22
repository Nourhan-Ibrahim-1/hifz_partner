import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/hifz_status.dart';
import '../providers/app_auth_provider.dart';
import '../providers/progress_provider.dart';
import '../providers/quran_provider.dart';
import '../services/quran_api_service.dart';
import '../widgets/error_view.dart';
import 'surah_reader_screen.dart';

class SurahsScreen extends StatefulWidget {
  const SurahsScreen({super.key});

  @override
  State<SurahsScreen> createState() => _SurahsScreenState();
}

class _SurahsScreenState extends State<SurahsScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Start loading after the first frame is drawn
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<QuranProvider>().loadSurahs();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<QuranProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Surahs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
            onPressed: () => context.read<AppAuthProvider>().signOut(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              onChanged: provider.search,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search by name or number',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          // Live counters, updated from Firestore in real time
          Consumer<ProgressProvider>(
            builder: (context, progress, _) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                // Wrap moves chips to a new line on narrow screens
                child: Wrap(
                  spacing: 8,
                  children: [
                    Chip(label: Text('✅ ${progress.memorizedCount} memorized')),
                    Chip(label: Text('📖 ${progress.learningCount} learning')),
                  ],
                ),
              ),
            ),
          ),
          Expanded(child: _buildBody(provider)),
        ],
      ),
    );
  }

  Widget _buildBody(QuranProvider provider) {
    return switch (provider.state) {
      LoadState.idle ||
      LoadState.loading =>
        const Center(child: CircularProgressIndicator()),
      LoadState.error => ErrorView(
          type: provider.error!.type,
          message: provider.error!.message,
          onRetry: provider.loadSurahs,
        ),
      LoadState.loaded => _buildList(provider),
    };
  }

  Widget _buildList(QuranProvider provider) {
    final surahs = provider.filteredSurahs;
    final progress = context.watch<ProgressProvider>();

    // Empty state: the search matched nothing
    if (surahs.isEmpty) {
      return ErrorView(
        type: ApiErrorType.empty,
        message: 'No surah matches "${provider.query}"',
        buttonLabel: 'Clear search',
        onRetry: () {
          _searchController.clear();
          provider.search('');
        },
      );
    }

    return ListView.builder(
      itemCount: surahs.length,
      itemBuilder: (context, index) {
        final surah = surahs[index];
        final status = progress.statusOf(surah.number);

        return ListTile(
                    leading: Hero(
            tag: 'surah-${surah.number}',
            // Material keeps the text styled while the avatar is flying
            child: Material(
              type: MaterialType.transparency,
              child: CircleAvatar(
                backgroundColor: switch (status) {
                  HifzStatus.memorized => Colors.green.shade200,
                  HifzStatus.learning => Colors.orange.shade200,
                  null => null,
                },
                child: Text('${surah.number}'),
              ),
            ),
          ),
          title: Text(surah.englishName),
          subtitle: Text(
            [
              surah.englishNameTranslation,
              '${surah.numberOfAyahs} ayahs',
              if (status != null) status.label,
            ].join(' • '),
          ),
          trailing: Text(surah.name, style: const TextStyle(fontSize: 18)),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SurahReaderScreen(surah: surah),
              ),
            );
          },
        );
      },
    );
  }
}
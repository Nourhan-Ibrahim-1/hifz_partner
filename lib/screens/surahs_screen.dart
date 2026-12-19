import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_auth_provider.dart';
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
        return ListTile(
          leading: CircleAvatar(child: Text('${surah.number}')),
          title: Text(surah.englishName),
          subtitle: Text(
            '${surah.englishNameTranslation} • ${surah.numberOfAyahs} ayahs',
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
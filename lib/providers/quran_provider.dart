import 'package:flutter/foundation.dart';

import '../models/surah.dart';
import '../services/quran_api_service.dart';

enum LoadState { idle, loading, loaded, error }

class QuranProvider extends ChangeNotifier {
  final QuranApiService _api = QuranApiService();

  List<Surah> _surahs = [];
  LoadState _state = LoadState.idle;
  ApiException? _error;
  String _query = '';

  LoadState get state => _state;
  ApiException? get error => _error;
  String get query => _query;

  /// Removes Arabic diacritics and unifies alef forms,
  /// so typing "الفاتحة" matches "سُورَةُ ٱلْفَاتِحَةِ".
  String _normalize(String text) {
    return text
        .replaceAll(RegExp(r'[\u064B-\u0652\u0670\u0640]'), '')
        .replaceAll(RegExp('[\u0671\u0623\u0625\u0622]'), '\u0627')
        .toLowerCase()
        .trim();
  }

  /// Surahs that match the current search text.
  List<Surah> get filteredSurahs {
    if (_query.isEmpty) return _surahs;
    final q = _normalize(_query);
    return _surahs.where((s) {
      return _normalize(s.englishName).contains(q) ||
          _normalize(s.name).contains(q) ||
          s.number.toString() == q;
    }).toList();
  }

  Future<void> loadSurahs() async {
    _state = LoadState.loading;
    _error = null;
    notifyListeners();

    try {
      _surahs = await _api.getSurahs();
      _state = LoadState.loaded;
    } on ApiException catch (e) {
      _error = e;
      _state = LoadState.error;
    } catch (_) {
      // Any unexpected error (e.g. malformed JSON)
      _error = ApiException(ApiErrorType.server, 'Something went wrong');
      _state = LoadState.error;
    }

    notifyListeners();
  }

  void search(String text) {
    _query = text;
    notifyListeners();
  }
}
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models/ayah.dart';
import '../models/surah_detail.dart';
import '../services/quran_api_service.dart';
import 'quran_provider.dart';

/// Holds the state of one opened surah: its ayahs and audio playback.
class SurahReaderProvider extends ChangeNotifier {
  final int surahNumber;
  final QuranApiService _api = QuranApiService();
  final AudioPlayer _player = AudioPlayer();

  SurahReaderProvider(this.surahNumber);

  SurahDetail? _surah;
  LoadState _state = LoadState.idle;
  ApiException? _error;
  int? _playingAyah; // numberInSurah of the ayah being played
  bool _disposed = false;

  SurahDetail? get surah => _surah;
  LoadState get state => _state;
  ApiException? get error => _error;
  int? get playingAyah => _playingAyah;

  Future<void> load() async {
    _state = LoadState.loading;
    _error = null;
    notifyListeners();

    try {
      _surah = await _api.getSurahDetail(surahNumber);
      _state = LoadState.loaded;
    } on ApiException catch (e) {
      _error = e;
      _state = LoadState.error;
    } catch (_) {
      _error = ApiException(ApiErrorType.server, 'Something went wrong');
      _state = LoadState.error;
    }

    if (_disposed) return;
    notifyListeners();
  }

  /// Plays an ayah. Tapping the playing ayah again stops it.
  /// Returns false if the audio could not be played.
  Future<bool> playAyah(Ayah ayah) async {
    if (_playingAyah == ayah.numberInSurah) {
      await stop();
      return true;
    }

    final current = ayah.numberInSurah;
    _playingAyah = current;
    notifyListeners();

    var success = true;
    try {
      await _player.setUrl(ayah.audioUrl);
      // play() returns as soon as playback starts, so we don't await it
      unawaited(_player.play());
      // Wait until the ayah finishes or the player is stopped
      await _player.processingStateStream.firstWhere(
        (state) =>
            state == ProcessingState.completed ||
            state == ProcessingState.idle,
      );
    } catch (e) {
      debugPrint('AUDIO error: $e');
      success = false;
    }

    // The screen may have been closed while the audio was playing
    if (_disposed) return false;

    // Only reset if the user did not switch to another ayah meanwhile
    if (_playingAyah == current) {
      _playingAyah = null;
      notifyListeners();
    }
    return success;
  }

  Future<void> stop() async {
    await _player.stop();
    _playingAyah = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    // Release the audio player when the screen closes
    _player.dispose();
    super.dispose();
  }
}
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/surah.dart';
import '../models/surah_detail.dart';

/// The kinds of errors the UI shows different messages for.
enum ApiErrorType { offline, timeout, server, empty }

/// Custom exception that carries the error type to the UI.
class ApiException implements Exception {
  final ApiErrorType type;
  final String message;

  ApiException(this.type, this.message);

  @override
  String toString() => message;
}

class QuranApiService {
  static const String _baseUrl = 'https://api.alquran.cloud/v1';
  static const Duration _timeout = Duration(seconds: 10);

  /// Sends a GET request and returns the "data" part of the response.
  /// Converts low-level errors into ApiException.
  Future<dynamic> _get(String path) async {
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl$path'))
          .timeout(_timeout);

      if (response.statusCode != 200) {
        throw ApiException(
          ApiErrorType.server,
          'Server error (${response.statusCode})',
        );
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      return body['data'];
    } on SocketException {
      throw ApiException(ApiErrorType.offline, 'No internet connection');
    } on TimeoutException {
      throw ApiException(ApiErrorType.timeout, 'The request took too long');
    } on http.ClientException {
      throw ApiException(ApiErrorType.offline, 'Could not reach the server');
    }
  }

  /// Returns the list of all 114 surahs (without ayahs).
  Future<List<Surah>> getSurahs() async {
    final data = await _get('/surah') as List<dynamic>;

    if (data.isEmpty) {
      throw ApiException(ApiErrorType.empty, 'No surahs found');
    }

    return data
        .map((e) => Surah.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Returns one surah with its ayahs, text and audio.
  Future<SurahDetail> getSurahDetail(
    int number, {
    String reciter = 'ar.alafasy',
  }) async {
    final data = await _get('/surah/$number/$reciter') as Map<String, dynamic>;
    final detail = SurahDetail.fromJson(data);

    if (detail.ayahs.isEmpty) {
      throw ApiException(ApiErrorType.empty, 'This surah has no ayahs');
    }

    return detail;
  }
}
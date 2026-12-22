import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Carries a user-friendly upload error message.
class UploadException implements Exception {
  final String message;

  UploadException(this.message);

  @override
  String toString() => message;
}

/// Uploads audio files to Cloudinary using an unsigned upload preset.
/// No API secret is stored in the app.
class CloudinaryService {
  static const String _cloudName = 'r8alj7el';
  static const String _uploadPreset = 'hifz_unsigned';
  static const int _maxBytes = 10 * 1024 * 1024; // 10 MB

  /// Uploads the file and returns its secure HTTPS URL.
  Future<String> uploadAudio(File file) async {
    if (await file.length() > _maxBytes) {
      throw UploadException('Recording is too large (max 10 MB).');
    }

    // Cloudinary stores audio under the "video" resource type
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/video/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    try {
      final streamed = await request.send().timeout(
            const Duration(seconds: 60),
          );
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode != 200) {
        throw UploadException('Upload failed (${response.statusCode}).');
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      return body['secure_url'] as String;
    } on SocketException {
      throw UploadException('No internet connection.');
    } on TimeoutException {
      throw UploadException('Upload took too long. Try again.');
    } on http.ClientException {
      throw UploadException('Could not reach the server.');
    }
  }
}
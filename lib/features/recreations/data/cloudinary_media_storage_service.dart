import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shotti_app/core/logging/app_logger.dart';

/// Abstract contract for cloud image storage providers (Cloudinary, Supabase, Firebase).
abstract class BaseCloudMediaStorageService {
  Future<String> uploadImage({required String filePath, String? folder});
}

/// Cloudinary implementation using direct unsigned multipart uploads.
///
/// Does NOT require private API secrets in the mobile client.
class CloudinaryMediaStorageService implements BaseCloudMediaStorageService {
  CloudinaryMediaStorageService({
    String? cloudName,
    String? uploadPreset,
    http.Client? httpClient,
  }) : _cloudName =
           cloudName ??
           const String.fromEnvironment(
             'CLOUDINARY_CLOUD_NAME',
             defaultValue: 'h8xwkhtc',
           ),
       _uploadPreset =
           uploadPreset ??
           const String.fromEnvironment(
             'CLOUDINARY_UPLOAD_PRESET',
             defaultValue: 'shotti_unsigned',
           ),
       _client = httpClient ?? http.Client();

  final String _cloudName;
  final String _uploadPreset;
  final http.Client _client;

  String get cloudName => _cloudName;
  String get uploadPreset => _uploadPreset;

  @override
  Future<String> uploadImage({required String filePath, String? folder}) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw StateError('Cannot upload non-existent file at: $filePath');
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
    );

    try {
      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = _uploadPreset;

      if (folder != null && folder.isNotEmpty) {
        request.fields['folder'] = folder;
      }

      request.files.add(await http.MultipartFile.fromPath('file', file.path));

      AppLogger.i(
        'Initiating Cloudinary unsigned upload to cloud "$_cloudName"...',
        component: 'Cloudinary',
      );

      final streamedResponse = await _client.send(request);
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final secureUrl = data['secure_url'] as String;

        AppLogger.i(
          'Cloudinary upload successful: $secureUrl',
          component: 'Cloudinary',
        );

        return secureUrl;
      } else {
        AppLogger.e(
          'Cloudinary upload failed (${response.statusCode}): ${response.body}',
          component: 'Cloudinary',
        );
        throw HttpException(
          'Cloudinary upload error (${response.statusCode}): ${response.body}',
          uri: uri,
        );
      }
    } catch (error, stackTrace) {
      AppLogger.e(
        'Failed to upload photo to Cloudinary: $error',
        component: 'Cloudinary',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }
}

/// Riverpod provider for cloud media storage service.
final cloudMediaStorageServiceProvider = Provider<BaseCloudMediaStorageService>(
  (ref) {
    return CloudinaryMediaStorageService();
  },
);

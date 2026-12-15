import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum GalleryAccessStatus { granted, limited, denied, unsupported }

@immutable
class DeviceGalleryPhoto {
  const DeviceGalleryPhoto({
    required this.id,
    this.filePath,
    this.contentUri,
    this.thumbnailBytes,
    this.dateAddedSeconds = 0,
  });

  final String id;
  final String? filePath;
  final String? contentUri;
  final Uint8List? thumbnailBytes;
  final int dateAddedSeconds;
}

abstract class BaseDeviceGalleryService {
  Future<GalleryAccessStatus> checkPermission();
  Future<GalleryAccessStatus> requestPermission();
  Future<List<DeviceGalleryPhoto>> loadRecentPhotos({int limit = 48});
  Future<String?> resolvePhotoToFilePath(DeviceGalleryPhoto photo);
}

class DeviceGalleryService implements BaseDeviceGalleryService {
  static const MethodChannel _channel = MethodChannel('shotti/device_gallery');

  /// Session-level cache so reopening the Photos tab renders device photos
  /// immediately without an empty/loading flash.
  static List<DeviceGalleryPhoto>? cachedPhotos;
  static GalleryAccessStatus? cachedStatus;
  static bool hasAutoPromptedPermission = false;

  GalleryAccessStatus _parseStatus(String? raw) => switch (raw) {
    'granted' => GalleryAccessStatus.granted,
    'limited' => GalleryAccessStatus.limited,
    'denied' => GalleryAccessStatus.denied,
    _ => GalleryAccessStatus.unsupported,
  };

  @override
  Future<GalleryAccessStatus> checkPermission() async {
    if (!Platform.isAndroid) return GalleryAccessStatus.unsupported;
    try {
      final raw = await _channel.invokeMethod<String>('checkPermission');
      final parsed = _parseStatus(raw);
      cachedStatus = parsed;
      return parsed;
    } on MissingPluginException {
      return GalleryAccessStatus.unsupported;
    } on PlatformException {
      return GalleryAccessStatus.unsupported;
    }
  }

  @override
  Future<GalleryAccessStatus> requestPermission() async {
    if (!Platform.isAndroid) return GalleryAccessStatus.unsupported;
    try {
      final raw = await _channel.invokeMethod<String>('requestPermission');
      final parsed = _parseStatus(raw);
      cachedStatus = parsed;
      return parsed;
    } on MissingPluginException {
      return GalleryAccessStatus.unsupported;
    } on PlatformException {
      return GalleryAccessStatus.denied;
    }
  }

  @override
  Future<List<DeviceGalleryPhoto>> loadRecentPhotos({int limit = 48}) async {
    if (!Platform.isAndroid) return const <DeviceGalleryPhoto>[];
    try {
      final rawList = await _channel.invokeMethod<List<dynamic>>(
        'loadRecentPhotos',
        <String, Object?>{'limit': limit},
      );
      if (rawList == null) return const <DeviceGalleryPhoto>[];

      final photos = <DeviceGalleryPhoto>[];
      for (final item in rawList) {
        if (item is! Map) continue;
        final id = item['id']?.toString();
        final uri = item['uri']?.toString();
        final thumb = item['thumbnail'];
        final dateAdded = item['dateAdded'];
        if (id == null || uri == null) continue;
        photos.add(
          DeviceGalleryPhoto(
            id: id,
            contentUri: uri,
            thumbnailBytes: thumb is Uint8List ? thumb : null,
            dateAddedSeconds: dateAdded is int ? dateAdded : 0,
          ),
        );
      }
      cachedPhotos = photos;
      return photos;
    } on MissingPluginException {
      return const <DeviceGalleryPhoto>[];
    } on PlatformException {
      return const <DeviceGalleryPhoto>[];
    }
  }

  @override
  Future<String?> resolvePhotoToFilePath(DeviceGalleryPhoto photo) async {
    final existingPath = photo.filePath;
    if (existingPath != null &&
        existingPath.isNotEmpty &&
        File(existingPath).existsSync()) {
      return existingPath;
    }
    if (!Platform.isAndroid || photo.contentUri == null) {
      return null;
    }
    try {
      return await _channel.invokeMethod<String>(
        'resolvePhoto',
        <String, Object?>{'uri': photo.contentUri, 'id': photo.id},
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}

final deviceGalleryServiceProvider = Provider<BaseDeviceGalleryService>((ref) {
  return DeviceGalleryService();
});

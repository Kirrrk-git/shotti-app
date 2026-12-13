import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shotti_app/core/logging/app_logger.dart';

abstract class BaseLocalMediaStorage {
  Future<String> persistMediaFile(String sourcePath, {required String prefix});
  Future<void> deleteMediaFile(String filePath);
}

/// Manages app-owned persistent media files in the application documents directory.
class LocalMediaStorage implements BaseLocalMediaStorage {
  const LocalMediaStorage({this.folderName = 'recreations'});

  /// Sub-folder under app documents. Inbox uses its own folder so deleting an
  /// inbox entry never removes a file owned by a saved recreation pair.
  final String folderName;

  Future<Directory> _getStorageDirectory() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(docsDir.path, folderName));
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    return folder;
  }

  @override
  Future<String> persistMediaFile(
    String sourcePath, {
    required String prefix,
  }) async {
    try {
      final sourceFile = File(sourcePath);
      if (!await sourceFile.exists()) {
        throw StateError('Source media file does not exist at $sourcePath');
      }

      final dir = await _getStorageDirectory();
      // If the file is already stored in the app's persistent storage directory, avoid duplicating it
      if (p.isWithin(dir.path, sourcePath)) {
        return sourcePath;
      }
      final ext = p.extension(sourcePath);
      final filename = '${prefix}_${DateTime.now().millisecondsSinceEpoch}$ext';
      final destinationPath = p.join(dir.path, filename);

      await sourceFile.copy(destinationPath);

      AppLogger.i(
        'Persisted media file to: $destinationPath',
        component: 'LocalMediaStorage',
      );
      return destinationPath;
    } catch (error, stackTrace) {
      AppLogger.e(
        'Failed to persist media file from $sourcePath: $error',
        component: 'LocalMediaStorage',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  @override
  Future<void> deleteMediaFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        AppLogger.i(
          'Deleted media file: $filePath',
          component: 'LocalMediaStorage',
        );
      }
    } catch (error) {
      AppLogger.w(
        'Failed to delete media file at $filePath: $error',
        component: 'LocalMediaStorage',
        error: error,
      );
    }
  }
}

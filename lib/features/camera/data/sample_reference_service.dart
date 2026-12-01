import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';

abstract class BaseSampleReferenceService {
  List<SampleReferenceItem> getSampleReferences();
  Future<ReferenceImage> loadSampleReference(SampleReferenceItem item);
}

class SampleReferenceService implements BaseSampleReferenceService {
  const SampleReferenceService();

  static const List<SampleReferenceItem> samples = [
    SampleReferenceItem(
      id: 'sample_portrait',
      title: 'Golden Hour Portrait',
      category: 'Portrait',
      description: 'Warm solo portrait with head-and-shoulders composition and natural lighting.',
      assetPath: 'assets/sample_references/sample_portrait.jpg',
      tips: 'Position subject eyes along the upper horizontal third.',
      width: 896,
      height: 1200,
    ),
    SampleReferenceItem(
      id: 'sample_flatlay',
      title: 'Coffee & Journal Flat-Lay',
      category: 'Flat Lay',
      description:
          'Top-down minimalist arrangement of morning espresso and notes.',
      assetPath: 'assets/sample_references/sample_flatlay_coffee.jpg',
      tips: 'Hold camera parallel to table surface and align center reticle.',
      width: 896,
      height: 1200,
    ),
    SampleReferenceItem(
      id: 'sample_architecture',
      title: 'Urban Perspective',
      category: 'Architecture',
      description: 'Street perspective with leading lines and balanced vertical geometry.',
      assetPath: 'assets/sample_references/sample_architecture.jpg',
      tips: 'Use the horizon leveler to keep vertical lines perpendicular.',
      width: 896,
      height: 1200,
    ),
  ];

  @override
  List<SampleReferenceItem> getSampleReferences() => samples;

  @override
  Future<ReferenceImage> loadSampleReference(SampleReferenceItem item) async {
    String cachedFilePath = '';
    try {
      final tempDir = await getTemporaryDirectory();
      final cacheFile = File('${tempDir.path}/${item.id}.jpg');

      if (!await cacheFile.exists() || (await cacheFile.length()) == 0) {
        final byteData = await rootBundle.load(item.assetPath);
        final bytes = byteData.buffer.asUint8List(
          byteData.offsetInBytes,
          byteData.lengthInBytes,
        );
        await cacheFile.writeAsBytes(bytes, flush: true);
        AppLogger.i(
          'Cached sample reference: ${item.id} to ${cacheFile.path}',
          component: 'SampleRefService',
        );
      }
      cachedFilePath = cacheFile.path;
    } catch (error) {
      AppLogger.w(
        'Optional sample reference caching deferred, using direct asset fallback: $error',
        component: 'SampleRefService',
        error: error,
      );
    }

    return ReferenceImage(
      id: item.id,
      filePath: cachedFilePath,
      assetPath: item.assetPath,
      width: item.width,
      height: item.height,
      importedAt: DateTime.now(),
      title: item.title,
    );
  }
}

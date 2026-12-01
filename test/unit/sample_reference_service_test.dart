import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/camera/data/sample_reference_service.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';

class FakeSampleReferenceService implements BaseSampleReferenceService {
  @override
  List<SampleReferenceItem> getSampleReferences() {
    return const SampleReferenceService().getSampleReferences();
  }

  @override
  Future<ReferenceImage> loadSampleReference(SampleReferenceItem item) async {
    return ReferenceImage(
      id: item.id,
      filePath: '/cached/${item.id}.jpg',
      width: 1080,
      height: 1920,
      importedAt: DateTime(2026, 10, 28),
      title: item.title,
    );
  }
}

void main() {
  group('SampleReferenceService Unit Tests', () {
    const service = SampleReferenceService();

    test('Provides 3 pre-bundled sample references', () {
      final samples = service.getSampleReferences();
      expect(samples.length, 3);
    });

    test('All sample items have valid required metadata', () {
      final samples = service.getSampleReferences();

      for (final sample in samples) {
        expect(sample.id.isNotEmpty, isTrue);
        expect(sample.title.isNotEmpty, isTrue);
        expect(sample.category.isNotEmpty, isTrue);
        expect(sample.description.isNotEmpty, isTrue);
        expect(
          sample.assetPath.startsWith('assets/sample_references/'),
          isTrue,
        );
        expect(sample.tips.isNotEmpty, isTrue);
      }
    });

    test('Contains portrait, flat lay, and architecture compositions', () {
      final samples = service.getSampleReferences();
      final categories = samples.map((s) => s.category).toList();

      expect(categories, contains('Portrait'));
      expect(categories, contains('Flat Lay'));
      expect(categories, contains('Architecture'));
    });

    test(
      'FakeSampleReferenceService loads fake ReferenceImage properly',
      () async {
        final fake = FakeSampleReferenceService();
        final sample = fake.getSampleReferences().first;
        final refImage = await fake.loadSampleReference(sample);

        expect(refImage.id, sample.id);
        expect(refImage.title, sample.title);
        expect(refImage.width, 1080);
        expect(refImage.height, 1920);
      },
    );
  });
}

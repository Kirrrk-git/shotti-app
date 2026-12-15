import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/domain/recreation_repository.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';

class FakeRecreationRepository implements RecreationRepository {
  final List<RecreationPair> items = [];

  @override
  Future<List<RecreationPair>> getRecentRecreations({int limit = 20}) async {
    return List.from(items);
  }

  @override
  Future<RecreationPair?> getRecreationById(String id) async {
    try {
      return items.firstWhere((element) => element.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveRecreation(RecreationPair pair) async {
    items.insert(0, pair);
  }

  @override
  Future<void> deleteRecreation(String id) async {
    items.removeWhere((element) => element.id == id);
  }

  @override
  Future<int> getRecreationCount() async => items.length;
}

void main() {
  late FakeRecreationRepository fakeRepo;
  late ProviderContainer container;

  setUp(() {
    fakeRepo = FakeRecreationRepository();
    container = ProviderContainer(
      overrides: [recreationRepositoryProvider.overrideWithValue(fakeRepo)],
    );
  });

  tearDown(() {
    container.dispose();
  });

  group('RecreationsNotifier Unit Tests', () {
    final testReference = ReferenceImage(
      id: 'ref_1',
      filePath: '/path/ref.jpg',
      width: 1080,
      height: 1920,
      importedAt: DateTime.now(),
      title: 'Test Inspiration',
    );

    const testTransform = OverlayTransform(
      opacity: 0.6,
      scale: 1.2,
      normalizedOffset: Offset(0.1, -0.1),
      isFlippedHorizontally: true,
      displayMode: OverlayDisplayMode.outline,
    );

    test('Loads initial empty list from repository', () async {
      final initial = await container.read(
        recreationsControllerProvider.future,
      );
      expect(initial, isEmpty);
    });

    test('saveRecreation persists pair and updates provider state', () async {
      final notifier = container.read(recreationsControllerProvider.notifier);

      final saved = await notifier.saveRecreation(
        capturedPath: '/path/captured.jpg',
        reference: testReference,
        overlayTransform: testTransform,
        referenceCoverFill: false,
        notes: 'Great framing alignment',
      );

      expect(saved.referenceId, 'ref_1');
      expect(saved.referenceTitle, 'Test Inspiration');
      expect(saved.overlayOpacity, 0.6);
      expect(saved.overlayScale, 1.2);
      expect(saved.isFlippedHorizontally, isTrue);
      expect(saved.overlayDisplayMode, OverlayDisplayMode.outline);
      expect(saved.referenceCoverFill, isFalse);
      expect(saved.referenceFraming.coverFill, isFalse);
      expect(saved.referenceFraming.normalizedOffset, const Offset(0.1, -0.1));
      expect(saved.notes, 'Great framing alignment');

      final current = await container.read(
        recreationsControllerProvider.future,
      );
      expect(current.length, 1);
      expect(current.first.id, saved.id);
    });

    test(
      'deleteRecreation removes pair from repository and provider state',
      () async {
        final notifier = container.read(recreationsControllerProvider.notifier);

        final saved = await notifier.saveRecreation(
          capturedPath: '/path/captured.jpg',
          reference: testReference,
          overlayTransform: testTransform,
        );

        final afterSave = await container.read(
          recreationsControllerProvider.future,
        );
        expect(afterSave.length, 1);

        await notifier.deleteRecreation(saved.id);

        final afterDelete = await container.read(
          recreationsControllerProvider.future,
        );
        expect(afterDelete, isEmpty);
        expect(await fakeRepo.getRecreationCount(), 0);
      },
    );
  });
}

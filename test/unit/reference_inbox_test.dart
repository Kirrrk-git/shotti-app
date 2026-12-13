import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/inbox/data/sqlite_reference_inbox_repository.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';
import 'package:shotti_app/features/inbox/presentation/reference_inbox_controller.dart';
import 'package:shotti_app/features/recreations/data/local_database.dart';
import 'package:shotti_app/features/recreations/data/local_media_storage.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/in_memory_inbox.dart';

class _FakeMediaStorage implements BaseLocalMediaStorage {
  final List<String> deleted = [];
  int _count = 0;

  @override
  Future<String> persistMediaFile(
    String sourcePath, {
    required String prefix,
  }) async => '/app/inbox/${prefix}_${_count++}.jpg';

  @override
  Future<void> deleteMediaFile(String filePath) async => deleted.add(filePath);
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Database db;
  late _FakeMediaStorage media;
  late SqliteReferenceInboxRepository repository;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: LocalDatabase.databaseVersion,
        onCreate: (db, version) => LocalDatabase.createSchema(db, version),
      ),
    );
    media = _FakeMediaStorage();
    repository = SqliteReferenceInboxRepository(
      localDatabase: LocalDatabase(db: db),
      mediaStorage: media,
    );
  });

  tearDown(() => db.close());

  group('SqliteReferenceInboxRepository', () {
    test('stores a shared image as an imageReceived entry', () async {
      final entry = await repository.addImage('/cache/a.jpg');

      expect(entry.kind, InboxItemKind.image);
      expect(entry.previewState, InboxPreviewState.imageReceived);
      expect(entry.isShootable, isTrue);
      expect((await repository.getAll()).single.id, entry.id);
    });

    test('stores a URL as a local bookmark with detected platform', () async {
      final entry = await repository.addUrl(
        Uri.parse('https://www.tiktok.com/@a/video/1'),
      );

      expect(entry.platform, SharedPlatform.tiktok);
      expect(entry.previewState, InboxPreviewState.urlReceived);
      expect(entry.isShootable, isFalse);
      expect(entry.sourceUrl, 'https://www.tiktok.com/@a/video/1');
    });

    test('attach then remove keeps the sourceUrl bookmark', () async {
      final bookmark = await repository.addUrl(
        Uri.parse('https://instagram.com/p/x'),
      );

      final attached = await repository.attachImage(bookmark.id, '/c/s.png');
      expect(attached.previewState, InboxPreviewState.screenshotAttached);
      expect(attached.isShootable, isTrue);

      final removed = await repository.removeAttachedImage(bookmark.id);
      expect(removed.previewState, InboxPreviewState.urlReceived);
      expect(removed.hasImage, isFalse);
      expect(removed.sourceUrl, 'https://instagram.com/p/x');
      expect(media.deleted, [attached.imagePath]);
      expect((await repository.getAll()).single.sourceUrl, isNotNull);
    });

    test('removeAttachedImage never destroys an image-only entry', () async {
      final image = await repository.addImage('/cache/a.jpg');
      final result = await repository.removeAttachedImage(image.id);

      expect(result.hasImage, isTrue);
      expect(media.deleted, isEmpty);
    });

    test('replacing an attachment deletes the previous file', () async {
      final bookmark = await repository.addUrl(Uri.parse('https://a.example'));
      final first = await repository.attachImage(bookmark.id, '/c/1.png');
      await repository.attachImage(bookmark.id, '/c/2.png');

      expect(media.deleted, [first.imagePath]);
    });

    test('delete removes the row and its owned image', () async {
      final image = await repository.addImage('/cache/a.jpg');
      await repository.delete(image.id);

      expect(await repository.getAll(), isEmpty);
      expect(media.deleted, [image.imagePath]);
    });

    test('upgrade from v1 creates the inbox table', () async {
      final legacy = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(version: 1, onCreate: (db, _) async {}),
      );
      addTearDown(legacy.close);

      await LocalDatabase.onUpgrade(legacy, 1, 2);

      final tables = await legacy.rawQuery(
        "SELECT name FROM sqlite_master WHERE name = 'reference_inbox'",
      );
      expect(tables, hasLength(1));
    });

    test('applyPreview updates URL entry unless screenshotAttached', () async {
      final bookmark = await repository.addUrl(
        Uri.parse('https://www.tiktok.com/@a/video/1'),
      );
      final previewed = await repository.applyPreview(
        bookmark.id,
        previewState: InboxPreviewState.previewAvailable,
        previewImagePath: '/app/inbox/preview_0.jpg',
        title: 'Clean pose',
      );
      expect(previewed.previewState, InboxPreviewState.previewAvailable);
      expect(previewed.title, 'Clean pose');

      final attached = await repository.attachImage(bookmark.id, '/c/shot.png');
      final skipped = await repository.applyPreview(
        bookmark.id,
        previewState: InboxPreviewState.previewUnavailable,
        previewImagePath: '/app/inbox/preview_1.jpg',
      );
      expect(skipped.previewState, InboxPreviewState.screenshotAttached);
      expect(skipped.imagePath, attached.imagePath);
      expect(media.deleted, contains('/app/inbox/preview_1.jpg'));
    });
  });

  group('ReferenceInboxNotifier.ingest', () {
    ProviderContainer makeContainer() {
      final container = ProviderContainer(
        overrides: [
          referenceInboxRepositoryProvider.overrideWithValue(repository),
          linkPreviewServiceProvider.overrideWithValue(
            const NoopLinkPreviewService(),
          ),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('image + URL in one share becomes one attached bookmark', () async {
      final container = makeContainer();
      final added = await container
          .read(referenceInboxProvider.notifier)
          .ingest(
            const SharedPayload(
              imagePaths: ['/cache/s.png'],
              text: 'look https://www.instagram.com/p/abc/',
            ),
          );

      expect(added, hasLength(1));
      expect(added.single.previewState, InboxPreviewState.screenshotAttached);
      expect(added.single.platform, SharedPlatform.instagram);
    });

    test('text without a URL adds nothing', () async {
      final container = makeContainer();
      final added = await container
          .read(referenceInboxProvider.notifier)
          .ingest(const SharedPayload(text: 'hello there'));

      expect(added, isEmpty);
      expect(container.read(referenceInboxProvider).value, isEmpty);
    });

    test('multiple images each become their own entry', () async {
      final container = makeContainer();
      final added = await container
          .read(referenceInboxProvider.notifier)
          .ingest(const SharedPayload(imagePaths: ['/a.jpg', '/b.jpg']));

      expect(added, hasLength(2));
      expect(container.read(referenceInboxProvider).value, hasLength(2));
    });
  });
}

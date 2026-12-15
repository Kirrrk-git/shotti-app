import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/recreations/data/local_database.dart';
import 'package:shotti_app/features/recreations/data/local_media_storage.dart';
import 'package:shotti_app/features/recreations/data/sqlite_recreation_repository.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class FakeMediaStorage implements BaseLocalMediaStorage {
  final List<String> deletedFiles = [];

  @override
  Future<String> persistMediaFile(
    String sourcePath, {
    required String prefix,
  }) async {
    return '/fake_app_storage/${prefix}_persisted.jpg';
  }

  @override
  Future<void> deleteMediaFile(String filePath) async {
    deletedFiles.add(filePath);
  }
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Database db;
  late LocalDatabase localDatabase;
  late FakeMediaStorage fakeMediaStorage;
  late SqliteRecreationRepository repository;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) => LocalDatabase.createSchema(db, version),
      ),
    );

    localDatabase = LocalDatabase(db: db);
    fakeMediaStorage = FakeMediaStorage();
    repository = SqliteRecreationRepository(
      localDatabase: localDatabase,
      mediaStorage: fakeMediaStorage,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('SqliteRecreationRepository Unit Tests', () {
    final now = DateTime.utc(2026, 11, 2, 12, 00);

    final pairA = RecreationPair(
      id: 'rec_001',
      referenceId: 'ref_001',
      referenceImagePath: '/tmp/ref1.jpg',
      recreationImagePath: '/tmp/cap1.jpg',
      createdAt: now.subtract(const Duration(hours: 2)),
      referenceTitle: 'First Reference',
      overlayOpacity: 0.5,
      overlayScale: 1.0,
    );

    final pairB = RecreationPair(
      id: 'rec_002',
      referenceId: 'ref_002',
      referenceImagePath: '/tmp/ref2.jpg',
      recreationImagePath: '/tmp/cap2.jpg',
      createdAt: now,
      referenceTitle: 'Second Reference',
      overlayOpacity: 0.75,
      overlayScale: 1.5,
      isFlippedHorizontally: true,
      overlayDisplayMode: OverlayDisplayMode.split,
      referenceCoverFill: false,
    );

    test(
      'Saves recreation pair, migrates media paths, and retrieves by ID',
      () async {
        await repository.saveRecreation(pairA);

        final retrieved = await repository.getRecreationById('rec_001');
        expect(retrieved, isNotNull);
        expect(retrieved!.id, 'rec_001');
        expect(retrieved.referenceTitle, 'First Reference');
        expect(
          retrieved.referenceImagePath,
          '/fake_app_storage/ref_persisted.jpg',
        );
        expect(
          retrieved.recreationImagePath,
          '/fake_app_storage/rec_persisted.jpg',
        );
      },
    );

    test(
      'Preserves framing and display mode fields on save and load',
      () async {
        await repository.saveRecreation(pairB);

        final retrieved = await repository.getRecreationById('rec_002');
        expect(retrieved, isNotNull);
        expect(retrieved!.overlayDisplayMode, OverlayDisplayMode.split);
        expect(retrieved.referenceCoverFill, isFalse);
        expect(retrieved.overlayScale, 1.5);
        expect(retrieved.isFlippedHorizontally, isTrue);
      },
    );

    test(
      'Upgrade from v3 adds display mode and cover-fill columns with defaults',
      () async {
        final legacy = await databaseFactoryFfi.openDatabase(
          inMemoryDatabasePath,
          options: OpenDatabaseOptions(
            version: 3,
            singleInstance: false,
            onCreate: (legacyDb, _) async {
              await legacyDb.execute('''
                CREATE TABLE recreations (
                  id TEXT PRIMARY KEY,
                  owner_uid TEXT NOT NULL DEFAULT 'legacy_unscoped',
                  reference_id TEXT NOT NULL,
                  reference_image_path TEXT NOT NULL,
                  recreation_image_path TEXT NOT NULL,
                  created_at TEXT NOT NULL,
                  reference_title TEXT,
                  overlay_opacity REAL NOT NULL DEFAULT 0.5,
                  overlay_scale REAL NOT NULL DEFAULT 1.0,
                  overlay_dx REAL NOT NULL DEFAULT 0.0,
                  overlay_dy REAL NOT NULL DEFAULT 0.0,
                  is_flipped_horizontally INTEGER NOT NULL DEFAULT 0,
                  notes TEXT,
                  cloud_recreation_url TEXT,
                  cloud_reference_url TEXT
                )
              ''');
              await legacyDb.insert('recreations', {
                'id': 'rec_legacy',
                'reference_id': 'ref_legacy',
                'reference_image_path': '/legacy/ref.jpg',
                'recreation_image_path': '/legacy/rec.jpg',
                'created_at': '2026-01-01T00:00:00.000Z',
              });
            },
          ),
        );
        addTearDown(() async {
          if (legacy.isOpen) await legacy.close();
        });

        await LocalDatabase.onUpgrade(legacy, 3, 4);

        final columns = await legacy.rawQuery('PRAGMA table_info(recreations)');
        final names = columns.map((row) => row['name']).toSet();
        expect(names, contains('overlay_display_mode'));
        expect(names, contains('reference_cover_fill'));

        final rows = await legacy.query(
          'recreations',
          where: 'id = ?',
          whereArgs: ['rec_legacy'],
        );
        final pair = RecreationPair.fromMap(rows.single);
        expect(pair.overlayDisplayMode, OverlayDisplayMode.ghost);
        expect(pair.referenceCoverFill, isTrue);
      },
    );

    test('Queries recent recreations sorted newest first', () async {
      await repository.saveRecreation(pairA);
      await repository.saveRecreation(pairB);

      final list = await repository.getRecentRecreations();
      expect(list.length, 2);
      // pairB was created 2 hours later, so should be first
      expect(list.first.id, 'rec_002');
      expect(list.last.id, 'rec_001');
    });

    test('Counts saved recreations correctly', () async {
      expect(await repository.getRecreationCount(), 0);

      await repository.saveRecreation(pairA);
      expect(await repository.getRecreationCount(), 1);

      await repository.saveRecreation(pairB);
      expect(await repository.getRecreationCount(), 2);
    });

    test(
      'Deletes recreation pair from database and cleans up media files',
      () async {
        await repository.saveRecreation(pairA);
        expect(await repository.getRecreationCount(), 1);

        await repository.deleteRecreation('rec_001');
        expect(await repository.getRecreationCount(), 0);
        expect(await repository.getRecreationById('rec_001'), isNull);

        // Verify files were requested for deletion
        expect(
          fakeMediaStorage.deletedFiles,
          contains('/fake_app_storage/ref_persisted.jpg'),
        );
        expect(
          fakeMediaStorage.deletedFiles,
          contains('/fake_app_storage/rec_persisted.jpg'),
        );
      },
    );
  });
}

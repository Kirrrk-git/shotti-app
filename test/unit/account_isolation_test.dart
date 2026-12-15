import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/features/auth/presentation/account_scope_provider.dart';
import 'package:shotti_app/features/explore/presentation/saved_lookbook_provider.dart';
import 'package:shotti_app/features/inbox/data/sqlite_reference_inbox_repository.dart';
import 'package:shotti_app/features/recreations/data/local_database.dart';
import 'package:shotti_app/features/recreations/data/local_media_storage.dart';
import 'package:shotti_app/features/recreations/data/sqlite_recreation_repository.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/studio/presentation/studio_preferences.dart';
import 'package:shotti_app/features/studio/presentation/vault_folders_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _NoOpMediaStorage implements BaseLocalMediaStorage {
  const _NoOpMediaStorage();

  @override
  Future<void> deleteMediaFile(String? path) async {}

  @override
  Future<String> persistMediaFile(
    String sourcePath, {
    required String prefix,
  }) async => sourcePath;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('SQLite Account Data Isolation & Legacy Migration', () {
    test('Isolates recreations and inbox entries across Account A, Account B, and Guest', () async {
      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: LocalDatabase.databaseVersion,
          onCreate: LocalDatabase.createSchema,
          onUpgrade: LocalDatabase.onUpgrade,
        ),
      );
      addTearDown(() async => db.close());

      final localDb = LocalDatabase(db: db);
      const media = _NoOpMediaStorage();

      final repoA = SqliteRecreationRepository(
        localDatabase: localDb,
        mediaStorage: media,
        ownerUid: 'uid_account_a',
      );
      final repoB = SqliteRecreationRepository(
        localDatabase: localDb,
        mediaStorage: media,
        ownerUid: 'uid_account_b',
      );
      final repoGuest = SqliteRecreationRepository(
        localDatabase: localDb,
        mediaStorage: media,
        ownerUid: kGuestAccountScope,
      );

      await repoA.saveRecreation(
        RecreationPair(
          id: 'pair_a1',
          referenceId: 'ref_1',
          referenceImagePath: '/a/ref1.jpg',
          recreationImagePath: '/a/rec1.jpg',
          createdAt: DateTime(2026, 3, 1, 10),
          referenceTitle: 'Account A Shot 1',
        ),
      );
      await repoA.saveRecreation(
        RecreationPair(
          id: 'pair_a2',
          referenceId: 'ref_2',
          referenceImagePath: '/a/ref2.jpg',
          recreationImagePath: '/a/rec2.jpg',
          createdAt: DateTime(2026, 3, 1, 11),
          referenceTitle: 'Account A Shot 2',
        ),
      );
      await repoB.saveRecreation(
        RecreationPair(
          id: 'pair_b1',
          referenceId: 'ref_3',
          referenceImagePath: '/b/ref3.jpg',
          recreationImagePath: '/b/rec3.jpg',
          createdAt: DateTime(2026, 3, 1, 12),
          referenceTitle: 'Account B Shot 1',
        ),
      );
      await repoGuest.saveRecreation(
        RecreationPair(
          id: 'pair_g1',
          referenceId: 'ref_4',
          referenceImagePath: '/g/ref4.jpg',
          recreationImagePath: '/g/rec4.jpg',
          createdAt: DateTime(2026, 3, 1, 13),
          referenceTitle: 'Guest Shot 1',
        ),
      );

      final aList = await repoA.getRecentRecreations();
      final bList = await repoB.getRecentRecreations();
      final guestList = await repoGuest.getRecentRecreations();

      expect(aList.map((e) => e.id).toSet(), {'pair_a1', 'pair_a2'});
      expect(bList.map((e) => e.id).toSet(), {'pair_b1'});
      expect(guestList.map((e) => e.id).toSet(), {'pair_g1'});

      // Account B cannot read or delete Account A's records.
      expect(await repoB.getRecreationById('pair_a1'), isNull);
      await repoB.deleteRecreation('pair_a1');
      expect((await repoA.getRecentRecreations()).length, 2);

      // Reference Inbox isolation across accounts and guest.
      final inboxA = SqliteReferenceInboxRepository(
        localDatabase: localDb,
        mediaStorage: media,
        ownerUid: 'uid_account_a',
      );
      final inboxB = SqliteReferenceInboxRepository(
        localDatabase: localDb,
        mediaStorage: media,
        ownerUid: 'uid_account_b',
      );
      final inboxGuest = SqliteReferenceInboxRepository(
        localDatabase: localDb,
        mediaStorage: media,
        ownerUid: kGuestAccountScope,
      );

      await inboxA.addUrl(Uri.parse('https://example.com/a'));
      await inboxB.addUrl(Uri.parse('https://example.com/b'));
      await inboxGuest.addUrl(Uri.parse('https://example.com/g'));

      expect((await inboxA.getAll()).map((e) => e.sourceUrl), [
        'https://example.com/a',
      ]);
      expect((await inboxB.getAll()).map((e) => e.sourceUrl), [
        'https://example.com/b',
      ]);
      expect((await inboxGuest.getAll()).map((e) => e.sourceUrl), [
        'https://example.com/g',
      ]);
    });

    test('v2->v3 upgrade preserves legacy unscoped rows without leaking to accounts or guest', () async {
      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 2,
          onCreate: (db, version) async {
            await db.execute('''
                CREATE TABLE ${LocalDatabase.tableRecreations} (
                  id TEXT PRIMARY KEY,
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
            await db.execute('''
                CREATE TABLE ${LocalDatabase.tableReferenceInbox} (
                  id TEXT PRIMARY KEY,
                  kind TEXT NOT NULL,
                  platform TEXT NOT NULL,
                  source_url TEXT,
                  image_path TEXT,
                  preview_state TEXT NOT NULL,
                  title TEXT,
                  created_at TEXT NOT NULL
                )
              ''');
          },
        ),
      );
      addTearDown(() async => db.close());

      await db.insert(LocalDatabase.tableRecreations, {
        'id': 'legacy_pair_1',
        'reference_id': 'ref_old',
        'reference_image_path': '/old/ref.jpg',
        'recreation_image_path': '/old/rec.jpg',
        'created_at': DateTime(2026, 2, 1).toIso8601String(),
        'reference_title': 'Legacy Pre-Isolation Shot',
      });
      await db.insert(LocalDatabase.tableReferenceInbox, {
        'id': 'legacy_inbox_1',
        'kind': 'url',
        'platform': 'web',
        'source_url': 'https://example.com/legacy',
        'preview_state': 'url_received',
        'created_at': DateTime(2026, 2, 1).toIso8601String(),
      });

      await LocalDatabase.onUpgrade(db, 2, 3);
      final localDb = LocalDatabase(db: db);

      // Legacy rows are intact and audited under legacy_unscoped.
      final legacyCounts = await localDb.countLegacyUnscopedRecords();
      expect(legacyCounts.recreations, 1);
      expect(legacyCounts.inbox, 1);

      // Neither signed-in accounts nor guest inherit legacy unscoped rows.
      final repoA = SqliteRecreationRepository(
        localDatabase: localDb,
        mediaStorage: const _NoOpMediaStorage(),
        ownerUid: 'uid_account_a',
      );
      final repoGuest = SqliteRecreationRepository(
        localDatabase: localDb,
        mediaStorage: const _NoOpMediaStorage(),
        ownerUid: kGuestAccountScope,
      );
      expect(await repoA.getRecentRecreations(), isEmpty);
      expect(await repoGuest.getRecentRecreations(), isEmpty);
    });
  });

  group('Provider & SharedPreferences Account Switching', () {
    test('Isolates bookmarks, hidden items, Vault folders, and preferences when switching accounts', () async {
      SharedPreferences.setMockInitialValues({});

      // Step 1: Account A saves bookmarks, hides an item, creates a folder, and sets Launch to Camera.
      final containerA = ProviderContainer(
        overrides: [activeAccountScopeProvider.overrideWithValue('uid_a')],
      );
      containerA.read(savedLookbookProvider.notifier).toggle('sample_1');
      containerA.read(hiddenExploreProvider.notifier).hide('sample_2');
      await containerA
          .read(vaultFoldersProvider.notifier)
          .createFolder('Portraits');
      await containerA
          .read(launchDirectlyToCameraProvider.notifier)
          .setEnabled(true);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(containerA.read(savedLookbookProvider), contains('sample_1'));
      expect(containerA.read(hiddenExploreProvider), contains('sample_2'));
      expect(
        containerA.read(vaultFoldersProvider).map((f) => f.name),
        contains('Portraits'),
      );
      expect(containerA.read(launchDirectlyToCameraProvider), isTrue);
      containerA.dispose();

      // Step 2: Account B signs in -> must NOT see Account A's data.
      final containerB = ProviderContainer(
        overrides: [activeAccountScopeProvider.overrideWithValue('uid_b')],
      );
      containerB.read(savedLookbookProvider);
      containerB.read(hiddenExploreProvider);
      containerB.read(vaultFoldersProvider);
      containerB.read(launchDirectlyToCameraProvider);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(containerB.read(savedLookbookProvider), isEmpty);
      expect(containerB.read(hiddenExploreProvider), isEmpty);
      expect(containerB.read(vaultFoldersProvider), isEmpty);
      expect(containerB.read(launchDirectlyToCameraProvider), isFalse);

      containerB.read(savedLookbookProvider.notifier).toggle('sample_9');
      await containerB
          .read(vaultFoldersProvider.notifier)
          .createFolder('B Street');
      await Future<void>.delayed(const Duration(milliseconds: 30));
      containerB.dispose();

      // Step 3: Guest opens app -> isolated from both Account A and Account B.
      final containerGuest = ProviderContainer(
        overrides: [
          activeAccountScopeProvider.overrideWithValue(kGuestAccountScope),
        ],
      );
      containerGuest.read(savedLookbookProvider);
      containerGuest.read(vaultFoldersProvider);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(containerGuest.read(savedLookbookProvider), isEmpty);
      expect(containerGuest.read(vaultFoldersProvider), isEmpty);
      containerGuest.dispose();

      // Step 4: Returning to Account A restores Account A's exact state cleanly.
      final containerAReturn = ProviderContainer(
        overrides: [activeAccountScopeProvider.overrideWithValue('uid_a')],
      );
      containerAReturn.read(savedLookbookProvider);
      containerAReturn.read(hiddenExploreProvider);
      containerAReturn.read(vaultFoldersProvider);
      containerAReturn.read(launchDirectlyToCameraProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(containerAReturn.read(savedLookbookProvider), {'sample_1'});
      expect(containerAReturn.read(hiddenExploreProvider), {'sample_2'});
      expect(containerAReturn.read(vaultFoldersProvider).map((f) => f.name), [
        'Portraits',
      ]);
      expect(containerAReturn.read(launchDirectlyToCameraProvider), isTrue);
      containerAReturn.dispose();
    });
  });
}

import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/recreations/data/local_database.dart';
import 'package:shotti_app/features/recreations/data/local_media_storage.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/domain/recreation_repository.dart';
import 'package:sqflite/sqflite.dart';

/// SQLite-backed implementation of [RecreationRepository].
class SqliteRecreationRepository implements RecreationRepository {
  SqliteRecreationRepository({
    LocalDatabase? localDatabase,
    BaseLocalMediaStorage? mediaStorage,
  }) : _localDatabase = localDatabase ?? LocalDatabase(),
       _mediaStorage = mediaStorage ?? const LocalMediaStorage();

  final LocalDatabase _localDatabase;
  final BaseLocalMediaStorage _mediaStorage;

  @override
  Future<List<RecreationPair>> getRecentRecreations({int limit = 20}) async {
    try {
      final db = await _localDatabase.database;
      final results = await db.query(
        LocalDatabase.tableRecreations,
        orderBy: 'created_at DESC',
        limit: limit,
      );

      return results.map(RecreationPair.fromMap).toList();
    } catch (error, stackTrace) {
      AppLogger.e(
        'Failed to query recent recreations: $error',
        component: 'SqliteRecreationRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return [];
    }
  }

  @override
  Future<RecreationPair?> getRecreationById(String id) async {
    try {
      final db = await _localDatabase.database;
      final results = await db.query(
        LocalDatabase.tableRecreations,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (results.isEmpty) return null;
      return RecreationPair.fromMap(results.first);
    } catch (error, stackTrace) {
      AppLogger.e(
        'Failed to get recreation by ID $id: $error',
        component: 'SqliteRecreationRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  @override
  Future<void> saveRecreation(RecreationPair pair) async {
    try {
      // Ensure media files are moved to safe app-owned persistent storage
      final persistentRefPath = await _mediaStorage.persistMediaFile(
        pair.referenceImagePath,
        prefix: 'ref',
      );
      final persistentCapPath = await _mediaStorage.persistMediaFile(
        pair.recreationImagePath,
        prefix: 'rec',
      );

      final persistedPair = pair.copyWith(
        referenceImagePath: persistentRefPath,
        recreationImagePath: persistentCapPath,
      );

      final db = await _localDatabase.database;
      await db.insert(
        LocalDatabase.tableRecreations,
        persistedPair.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      AppLogger.i(
        'Saved recreation pair "${persistedPair.id}" to local database',
        component: 'SqliteRecreationRepository',
      );
    } catch (error, stackTrace) {
      AppLogger.e(
        'Failed to save recreation pair "${pair.id}": $error',
        component: 'SqliteRecreationRepository',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  @override
  Future<void> deleteRecreation(String id) async {
    try {
      final existing = await getRecreationById(id);
      if (existing != null) {
        // Clean up app-owned media files from disk
        await _mediaStorage.deleteMediaFile(existing.referenceImagePath);
        await _mediaStorage.deleteMediaFile(existing.recreationImagePath);
      }

      final db = await _localDatabase.database;
      await db.delete(
        LocalDatabase.tableRecreations,
        where: 'id = ?',
        whereArgs: [id],
      );

      AppLogger.i(
        'Deleted recreation pair "$id" and its associated media files',
        component: 'SqliteRecreationRepository',
      );
    } catch (error, stackTrace) {
      AppLogger.e(
        'Failed to delete recreation pair "$id": $error',
        component: 'SqliteRecreationRepository',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  @override
  Future<int> getRecreationCount() async {
    try {
      final db = await _localDatabase.database;
      final count = Sqflite.firstIntValue(
        await db.rawQuery(
          'SELECT COUNT(*) FROM ${LocalDatabase.tableRecreations}',
        ),
      );
      return count ?? 0;
    } catch (error, stackTrace) {
      AppLogger.e(
        'Failed to count recreations: $error',
        component: 'SqliteRecreationRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return 0;
    }
  }
}

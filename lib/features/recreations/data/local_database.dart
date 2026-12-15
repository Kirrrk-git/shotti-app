import 'dart:async';

import 'package:path/path.dart' as p;
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/auth/presentation/account_scope_provider.dart';
import 'package:sqflite/sqflite.dart';

/// Database helper managing the local SQLite schema and lifecycle.
class LocalDatabase {
  LocalDatabase({this.db});

  static const String databaseName = 'shotti_local.db';
  static const int databaseVersion = 4;
  static const String tableRecreations = 'recreations';
  static const String tableReferenceInbox = 'reference_inbox';

  Database? db;

  Future<Database> get database async {
    if (db != null && db!.isOpen) {
      return db!;
    }
    db = await _initDatabase();
    return db!;
  }

  Future<Database> _initDatabase() async {
    try {
      final dbPath = await getDatabasesPath();
      final fullPath = p.join(dbPath, databaseName);

      return await openDatabase(
        fullPath,
        version: databaseVersion,
        onCreate: createSchema,
        onUpgrade: onUpgrade,
      );
    } catch (error, stackTrace) {
      AppLogger.e(
        'Failed to initialize local SQLite database: $error',
        component: 'LocalDatabase',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  static Future<void> createSchema(
    Database db, [
    int version = databaseVersion,
  ]) async {
    AppLogger.i(
      'Creating SQLite tables for version $version',
      component: 'LocalDatabase',
    );
    await db.execute('''
      CREATE TABLE $tableRecreations (
        id TEXT PRIMARY KEY,
        owner_uid TEXT NOT NULL DEFAULT '$kLegacyUnscopedOwner',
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
        overlay_display_mode TEXT NOT NULL DEFAULT 'ghost',
        reference_cover_fill INTEGER NOT NULL DEFAULT 1,
        notes TEXT,
        cloud_recreation_url TEXT,
        cloud_reference_url TEXT
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_recreations_created_at ON $tableRecreations (created_at DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_recreations_owner_created ON $tableRecreations (owner_uid, created_at DESC)',
    );
    await _createReferenceInboxTable(db);
  }

  static Future<void> _createReferenceInboxTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableReferenceInbox (
        id TEXT PRIMARY KEY,
        owner_uid TEXT NOT NULL DEFAULT '$kLegacyUnscopedOwner',
        kind TEXT NOT NULL,
        platform TEXT NOT NULL,
        source_url TEXT,
        image_path TEXT,
        preview_state TEXT NOT NULL,
        title TEXT,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_reference_inbox_created_at ON $tableReferenceInbox (created_at DESC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_reference_inbox_owner_created ON $tableReferenceInbox (owner_uid, created_at DESC)',
    );
  }

  static Future<void> _ensureOwnerUidColumn(
    Database db,
    String tableName,
    String indexName,
  ) async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
      [tableName],
    );
    if (tables.isEmpty) return;

    final cols = await db.rawQuery('PRAGMA table_info($tableName)');
    final hasOwnerCol = cols.any((row) => row['name'] == 'owner_uid');
    if (!hasOwnerCol) {
      await db.execute(
        "ALTER TABLE $tableName ADD COLUMN owner_uid TEXT NOT NULL DEFAULT '$kLegacyUnscopedOwner'",
      );
    }
    await db.execute(
      'CREATE INDEX IF NOT EXISTS $indexName ON $tableName (owner_uid, created_at DESC)',
    );
  }

  static Future<void> onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    AppLogger.i(
      'Upgrading SQLite database from $oldVersion to $newVersion',
      component: 'LocalDatabase',
    );
    if (oldVersion < 2) {
      await _createReferenceInboxTable(db);
    }
    if (oldVersion < 3) {
      await _ensureOwnerUidColumn(
        db,
        tableRecreations,
        'idx_recreations_owner_created',
      );
      await _ensureOwnerUidColumn(
        db,
        tableReferenceInbox,
        'idx_reference_inbox_owner_created',
      );
    }
    if (oldVersion < 4) {
      await _ensureColumn(
        db,
        tableRecreations,
        'overlay_display_mode',
        "TEXT NOT NULL DEFAULT 'ghost'",
      );
      await _ensureColumn(
        db,
        tableRecreations,
        'reference_cover_fill',
        'INTEGER NOT NULL DEFAULT 1',
      );
    }
  }

  static Future<void> _ensureColumn(
    Database db,
    String tableName,
    String columnName,
    String definition,
  ) async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
      [tableName],
    );
    if (tables.isEmpty) return;
    final cols = await db.rawQuery('PRAGMA table_info($tableName)');
    final hasColumn = cols.any((row) => row['name'] == columnName);
    if (!hasColumn) {
      await db.execute(
        'ALTER TABLE $tableName ADD COLUMN $columnName $definition',
      );
    }
  }

  /// Counts pre-isolation records tagged as [kLegacyUnscopedOwner] without
  /// deleting or reassigning them across user accounts.
  Future<({int recreations, int inbox})> countLegacyUnscopedRecords() async {
    try {
      final databaseClient = await database;
      final recCount =
          Sqflite.firstIntValue(
            await databaseClient.rawQuery(
              'SELECT COUNT(*) FROM $tableRecreations WHERE owner_uid = ?',
              [kLegacyUnscopedOwner],
            ),
          ) ??
          0;
      final inboxCount =
          Sqflite.firstIntValue(
            await databaseClient.rawQuery(
              'SELECT COUNT(*) FROM $tableReferenceInbox WHERE owner_uid = ?',
              [kLegacyUnscopedOwner],
            ),
          ) ??
          0;
      return (recreations: recCount, inbox: inboxCount);
    } catch (_) {
      return (recreations: 0, inbox: 0);
    }
  }

  Future<void> close() async {
    if (db != null && db!.isOpen) {
      await db!.close();
      db = null;
    }
  }
}

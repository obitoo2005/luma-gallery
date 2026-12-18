import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// User-facing data that MediaStore does not store: favorites, tags, local
/// analysis (hashes, blur, dominant color), album pin/hide state, app-managed
/// trash, the encrypted vault index and user collections.
class MediaMeta extends Table {
  TextColumn get assetId => text()();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  TextColumn get tags => text().withDefault(const Constant(''))();
  TextColumn get pHash => text().nullable()();
  TextColumn get contentHash => text().nullable()();
  RealColumn get blurScore => real().nullable()();
  IntColumn get dominantColor => integer().nullable()();
  IntColumn get width => integer().nullable()();
  IntColumn get height => integer().nullable()();
  IntColumn get sizeBytes => integer().nullable()();
  TextColumn get title => text().nullable()();
  TextColumn get mimeType => text().nullable()();
  IntColumn get dateAdded => integer().nullable()();
  IntColumn get durationMs => integer().nullable()();
  IntColumn get scanVersion => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{assetId};
}

class AlbumMeta extends Table {
  TextColumn get albumId => text()();
  TextColumn get name => text().withDefault(const Constant(''))();
  BoolColumn get pinned => boolean().withDefault(const Constant(false))();
  BoolColumn get hidden => boolean().withDefault(const Constant(false))();
  IntColumn get sortIndex => integer().withDefault(const Constant(0))();
  TextColumn get coverAssetId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{albumId};
}

class TrashEntry extends Table {
  TextColumn get id => text()();
  TextColumn get originalAssetId => text().nullable()();
  TextColumn get displayName => text()();
  TextColumn get mimeType => text()();
  BoolColumn get isVideo => boolean().withDefault(const Constant(false))();
  IntColumn get sizeBytes => integer().withDefault(const Constant(0))();
  IntColumn get deletedAt => integer()();
  TextColumn get storagePath => text()();
  IntColumn get width => integer().nullable()();
  IntColumn get height => integer().nullable()();
  IntColumn get durationMs => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class VaultEntry extends Table {
  TextColumn get id => text()();
  TextColumn get displayName => text()();
  TextColumn get mimeType => text()();
  BoolColumn get isVideo => boolean().withDefault(const Constant(false))();
  IntColumn get sizeBytes => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
  TextColumn get encryptedPath => text()();
  TextColumn get thumbPath => text().nullable()();
  IntColumn get width => integer().nullable()();
  IntColumn get height => integer().nullable()();
  IntColumn get durationMs => integer().nullable()();
  TextColumn get originalHash => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class Collections extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get createdAt => integer()();
  TextColumn get coverAssetId => text().nullable()();
  IntColumn get sortIndex => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class CollectionItems extends Table {
  TextColumn get collectionId => text()();
  TextColumn get assetId => text()();
  IntColumn get addedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{collectionId, assetId};
}

@DriftDatabase(
  tables: <Type>[
    MediaMeta,
    AlbumMeta,
    TrashEntry,
    VaultEntry,
    Collections,
    CollectionItems,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
        },
        beforeOpen: (OpeningDetails details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  static LazyDatabase _openConnection() {
    return LazyDatabase(() async {
      final Directory dir = await getApplicationDocumentsDirectory();
      final File file = File(p.join(dir.path, 'luma_gallery.sqlite'));
      return NativeDatabase.createInBackground(file);
    });
  }
}

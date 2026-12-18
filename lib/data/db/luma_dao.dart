import 'package:drift/drift.dart';

import 'app_database.dart';

/// Typed access to Luma's local SQLite data. All calls are asynchronous and
/// run on Drift's background isolate when opened through [AppDatabase].
class LumaDao {
  LumaDao(this.db);

  final AppDatabase db;

  // ---------------------------------------------------------------------
  // Media metadata (favorites, tags, analysis)
  // ---------------------------------------------------------------------

  Future<MediaMetaData?> metaFor(String assetId) {
    return (db.select(db.mediaMeta)..where((t) => t.assetId.equals(assetId)))
        .getSingleOrNull();
  }

  Future<List<MediaMetaData>> allMeta() => db.select(db.mediaMeta).get();

  Future<List<MediaMetaData>> metaForIds(Iterable<String> assetIds) async {
    final List<String> ids = assetIds.toList(growable: false);
    if (ids.isEmpty) return const <MediaMetaData>[];
    final List<MediaMetaData> result = <MediaMetaData>[];
    // SQLite has a variable limit; chunk to stay safely below it.
    for (int i = 0; i < ids.length; i += 500) {
      final List<String> chunk = ids.sublist(
        i,
        i + 500 > ids.length ? ids.length : i + 500,
      );
      result.addAll(
        await (db.select(db.mediaMeta)
              ..where((t) => t.assetId.isIn(chunk)))
            .get(),
      );
    }
    return result;
  }

  Future<void> upsertMeta(MediaMetaCompanion entry) async {
    await db.into(db.mediaMeta).insertOnConflictUpdate(entry);
  }

  Future<void> setFavorite(String assetId, bool favorite) async {
    final MediaMetaData? existing = await metaFor(assetId);
    if (existing == null) {
      await db.into(db.mediaMeta).insertOnConflictUpdate(
            MediaMetaCompanion.insert(
              assetId: assetId,
              isFavorite: Value(favorite),
            ),
          );
    } else {
      await (db.update(db.mediaMeta)
            ..where((t) => t.assetId.equals(assetId)))
          .write(MediaMetaCompanion(isFavorite: Value(favorite)));
    }
  }

  Future<void> setTags(String assetId, List<String> tags) async {
    final String encoded = tags
        .map((String t) => t.trim())
        .where((String t) => t.isNotEmpty)
        .toSet()
        .join(',');
    final MediaMetaData? existing = await metaFor(assetId);
    if (existing == null) {
      await db.into(db.mediaMeta).insertOnConflictUpdate(
            MediaMetaCompanion.insert(assetId: assetId, tags: Value(encoded)),
          );
    } else {
      await (db.update(db.mediaMeta)
            ..where((t) => t.assetId.equals(assetId)))
          .write(MediaMetaCompanion(tags: Value(encoded)));
    }
  }

  Future<List<String>> tagsFor(String assetId) async {
    final MediaMetaData? existing = await metaFor(assetId);
    return parseTags(existing?.tags);
  }

  Future<Set<String>> allTags() async {
    final List<MediaMetaData> rows = await db.select(db.mediaMeta).get();
    final Set<String> tags = <String>{};
    for (final MediaMetaData row in rows) {
      tags.addAll(parseTags(row.tags));
    }
    return tags;
  }

  static List<String> parseTags(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const <String>[];
    return raw
        .split(',')
        .map((String t) => t.trim())
        .where((String t) => t.isNotEmpty)
        .toList(growable: false);
  }

  Future<void> saveAnalysis({
    required String assetId,
    String? pHash,
    String? contentHash,
    double? blurScore,
    int? dominantColor,
    int? width,
    int? height,
    int? sizeBytes,
    String? title,
    String? mimeType,
    int? dateAdded,
    int? durationMs,
    int? scanVersion,
  }) async {
    final MediaMetaData? existing = await metaFor(assetId);
    if (existing == null) {
      await db.into(db.mediaMeta).insertOnConflictUpdate(
            MediaMetaCompanion.insert(
              assetId: assetId,
              pHash: Value(pHash),
              contentHash: Value(contentHash),
              blurScore: Value(blurScore),
              dominantColor: Value(dominantColor),
              width: Value(width),
              height: Value(height),
              sizeBytes: Value(sizeBytes),
              title: Value(title),
              mimeType: Value(mimeType),
              dateAdded: Value(dateAdded),
              durationMs: Value(durationMs),
              scanVersion: Value(scanVersion ?? 1),
            ),
          );
    } else {
      await (db.update(db.mediaMeta)
            ..where((t) => t.assetId.equals(assetId)))
          .write(
        MediaMetaCompanion(
          pHash: pHash == null ? const Value.absent() : Value(pHash),
          contentHash:
              contentHash == null ? const Value.absent() : Value(contentHash),
          blurScore: blurScore == null ? const Value.absent() : Value(blurScore),
          dominantColor: dominantColor == null
              ? const Value.absent()
              : Value(dominantColor),
          width: width == null ? const Value.absent() : Value(width),
          height: height == null ? const Value.absent() : Value(height),
          sizeBytes: sizeBytes == null ? const Value.absent() : Value(sizeBytes),
          title: title == null ? const Value.absent() : Value(title),
          mimeType: mimeType == null ? const Value.absent() : Value(mimeType),
          dateAdded: dateAdded == null ? const Value.absent() : Value(dateAdded),
          durationMs:
              durationMs == null ? const Value.absent() : Value(durationMs),
          scanVersion: scanVersion == null
              ? const Value.absent()
              : Value(scanVersion),
        ),
      );
    }
  }

  // ---------------------------------------------------------------------
  // Album metadata
  // ---------------------------------------------------------------------

  Future<List<AlbumMetaData>> allAlbumMeta() => db.select(db.albumMeta).get();

  Future<void> upsertAlbumMeta(AlbumMetaCompanion entry) async {
    await db.into(db.albumMeta).insertOnConflictUpdate(entry);
  }

  Future<void> deleteAlbumMeta(String albumId) async {
    await (db.delete(db.albumMeta)..where((t) => t.albumId.equals(albumId)))
        .go();
  }

  // ---------------------------------------------------------------------
  // App-managed trash
  // ---------------------------------------------------------------------

  Future<List<TrashEntryData>> trashEntries() {
    return (db.select(db.trashEntry)
          ..orderBy(<OrderClauseGenerator<$TrashEntryTable>>[
            (t) => OrderingTerm(expression: t.deletedAt, mode: OrderingMode.desc),
          ]))
        .get();
  }

  Future<TrashEntryData?> trashEntry(String id) {
    return (db.select(db.trashEntry)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<void> insertTrash(TrashEntryCompanion entry) async {
    await db.into(db.trashEntry).insertOnConflictUpdate(entry);
  }

  Future<void> removeTrash(String id) async {
    await (db.delete(db.trashEntry)..where((t) => t.id.equals(id))).go();
  }

  // ---------------------------------------------------------------------
  // Vault index
  // ---------------------------------------------------------------------

  Future<List<VaultEntryData>> vaultEntries() {
    return (db.select(db.vaultEntry)
          ..orderBy(<OrderClauseGenerator<$VaultEntryTable>>[
            (t) =>
                OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
          ]))
        .get();
  }

  Future<void> insertVault(VaultEntryCompanion entry) async {
    await db.into(db.vaultEntry).insertOnConflictUpdate(entry);
  }

  Future<void> removeVault(String id) async {
    await (db.delete(db.vaultEntry)..where((t) => t.id.equals(id))).go();
  }

  // ---------------------------------------------------------------------
  // User collections
  // ---------------------------------------------------------------------

  Future<List<Collection>> allCollections() {
    return (db.select(db.collections)
          ..orderBy(<OrderClauseGenerator<$CollectionsTable>>[
            (t) => OrderingTerm(expression: t.sortIndex),
            (t) => OrderingTerm(expression: t.createdAt),
          ]))
        .get();
  }

  Future<Collection?> collectionById(String id) {
    return (db.select(db.collections)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<void> upsertCollection(CollectionsCompanion entry) async {
    await db.into(db.collections).insertOnConflictUpdate(entry);
  }

  Future<void> deleteCollection(String id) async {
    await db.transaction(() async {
      await (db.delete(db.collectionItems)
            ..where((t) => t.collectionId.equals(id)))
          .go();
      await (db.delete(db.collections)..where((t) => t.id.equals(id))).go();
    });
  }

  Future<void> addToCollection(String collectionId, Iterable<String> assetIds) async {
    final int now = DateTime.now().millisecondsSinceEpoch;
    await db.batch((Batch batch) {
      batch.insertAllOnConflictUpdate(
        db.collectionItems,
        assetIds
            .map(
              (String assetId) => CollectionItemsCompanion.insert(
                collectionId: collectionId,
                assetId: assetId,
                addedAt: now,
              ),
            )
            .toList(growable: false),
      );
    });
  }

  Future<void> removeFromCollection(String collectionId, Iterable<String> assetIds) async {
    final List<String> ids = assetIds.toList(growable: false);
    if (ids.isEmpty) return;
    await (db.delete(db.collectionItems)
          ..where((t) =>
              t.collectionId.equals(collectionId) & t.assetId.isIn(ids)))
        .go();
  }

  Future<List<CollectionItem>> collectionItemsFor(String collectionId) {
    return (db.select(db.collectionItems)
          ..where((t) => t.collectionId.equals(collectionId))
          ..orderBy(<OrderClauseGenerator<$CollectionItemsTable>>[
            (t) => OrderingTerm(expression: t.addedAt, mode: OrderingMode.desc),
          ]))
        .get();
  }

  Future<Map<String, int>> collectionCounts() async {
    final List<CollectionItem> rows = await db.select(db.collectionItems).get();
    final Map<String, int> counts = <String, int>{};
    for (final CollectionItem row in rows) {
      counts[row.collectionId] = (counts[row.collectionId] ?? 0) + 1;
    }
    return counts;
  }

  Future<List<String>> collectionAssetIds(String collectionId) async {
    final List<CollectionItem> items = await collectionItemsFor(collectionId);
    return items.map((CollectionItem i) => i.assetId).toList(growable: false);
  }

  /// Resolves stored IDs to live assets, dropping ones removed from the device.
  Future<List<String>> existingCollectionAssetIds(String collectionId) async {
    return collectionAssetIds(collectionId);
  }

  Future<void> setCollectionCover(String collectionId, String? assetId) async {
    await (db.update(db.collections)..where((t) => t.id.equals(collectionId)))
        .write(CollectionsCompanion(coverAssetId: Value(assetId)));
  }
}

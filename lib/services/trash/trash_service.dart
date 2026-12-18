import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../core/platform/platform_bridge.dart';
import '../../data/db/app_database.dart';
import '../../data/db/luma_dao.dart';
import '../library/library_providers.dart';
import '../media/media_actions.dart';

class TrashException implements Exception {
  TrashException(this.message);
  final String message;
  @override
  String toString() => message;
}

@immutable
class TrashMoveResult {
  const TrashMoveResult({required this.entries, required this.failures});
  final List<TrashEntryData> entries;
  final List<String> failures;
}

/// App-managed Recently Deleted: copies the original into app-private storage,
/// removes the MediaStore item, and only then lists it in trash. Nothing is
/// permanently deleted without an explicit user confirmation.
class TrashService {
  TrashService({required this.dao, PlatformBridge? bridge})
      : bridge = bridge ?? PlatformBridge.instance;

  final LumaDao dao;
  final PlatformBridge bridge;

  Future<Directory> _trashRoot() async {
    final Directory support = await getApplicationSupportDirectory();
    final Directory root = Directory(p.join(support.path, 'luma', 'trash'));
    if (!await root.exists()) await root.create(recursive: true);
    return root;
  }

  Future<TrashEntryData> moveToTrash(AssetEntity asset) async {
    final Directory root = await _trashRoot();
    final String id = '${asset.id}_${DateTime.now().microsecondsSinceEpoch}';
    final Directory itemDir = Directory(p.join(root.path, id));
    await itemDir.create(recursive: true);
    final File dest = File(p.join(itemDir.path, 'media.bin'));
    final bool isVideo = asset.type == AssetType.video;
    final String mime = asset.mimeType ?? (isVideo ? 'video/mp4' : 'image/jpeg');
    final String displayName = ensureMediaName(
      asset.title,
      mime,
      fallbackId: asset.id,
    );
    try {
      final File? source = await safeAssetFile(asset, origin: true);
      if (source != null) {
        await source.copy(dest.path);
      } else {
        final Uint8List? bytes = await safeAssetBytes(asset, origin: true);
        if (bytes == null || bytes.isEmpty) {
          throw TrashException('Could not read "${asset.title ?? asset.id}".');
        }
        await dest.writeAsBytes(bytes, flush: true);
      }
      final int size = await dest.length();
      if (size <= 0) {
        throw TrashException('Could not back up "${asset.title ?? asset.id}" before deleting.');
      }
      await dao.insertTrash(
        TrashEntryCompanion.insert(
          id: id,
          originalAssetId: Value(asset.id),
          displayName: displayName,
          mimeType: mime,
          isVideo: Value(isVideo),
          sizeBytes: Value(size),
          deletedAt: DateTime.now().millisecondsSinceEpoch,
          storagePath: dest.path,
          width: Value(asset.width),
          height: Value(asset.height),
          durationMs: Value(asset.videoDuration.inMilliseconds),
        ),
      );
      final List<String> deleted = await PhotoManager.editor.deleteWithIds(<String>[asset.id]);
      if (!deleted.contains(asset.id)) {
        throw TrashException(
          'The system did not delete "${asset.title ?? asset.id}". Nothing was removed.',
        );
      }
      final TrashEntryData? saved = await dao.trashEntry(id);
      if (saved == null) throw TrashException('Trash index entry disappeared.');
      return saved;
    } catch (error) {
      // Roll back the private copy so trash never contains ghost items.
      try {
        if (await itemDir.exists()) await itemDir.delete(recursive: true);
      } catch (_) {}
      try {
        await dao.removeTrash(id);
      } catch (_) {}
      if (error is TrashException) rethrow;
      throw TrashException('Could not move "${asset.title ?? asset.id}" to trash: $error');
    }
  }

  Future<TrashMoveResult> moveMany(List<AssetEntity> assets) async {
    final List<TrashEntryData> moved = <TrashEntryData>[];
    final List<String> failures = <String>[];
    for (final AssetEntity asset in assets) {
      try {
        moved.add(await moveToTrash(asset));
      } catch (error) {
        failures.add('$error');
      }
    }
    return TrashMoveResult(entries: moved, failures: failures);
  }

  /// Restores an item back into MediaStore and removes it from app trash only
  /// after the system confirms the new asset exists.
  Future<AssetEntity> restore(TrashEntryData entry) async {
    final File file = File(entry.storagePath);
    if (!await file.exists()) {
      throw TrashException('The trashed file for "${entry.displayName}" is missing.');
    }
    AssetEntity? saved;
    try {
      if (entry.isVideo) {
        saved = await PhotoManager.editor.saveVideo(file, title: entry.displayName);
      } else {
        final Uint8List bytes = await file.readAsBytes();
        if (bytes.isEmpty) {
          throw TrashException('The trashed file for "${entry.displayName}" is empty.');
        }
        saved = await PhotoManager.editor.saveImage(
          bytes,
          filename: entry.displayName,
          title: entry.displayName,
        );
      }
    } catch (error) {
      if (error is TrashException) rethrow;
      throw TrashException('Could not restore "${entry.displayName}": $error');
    }
    if (saved.id.isEmpty) {
      throw TrashException('The system did not accept "${entry.displayName}". It stays in trash.');
    }
    await dao.removeTrash(entry.id);
    await _deleteItemDir(entry.storagePath);
    return saved;
  }

  Future<void> deleteForever(TrashEntryData entry) async {
    await _deleteItemDir(entry.storagePath);
    await dao.removeTrash(entry.id);
  }

  Future<int> emptyTrash() async {
    final List<TrashEntryData> entries = await dao.trashEntries();
    for (final TrashEntryData entry in entries) {
      await deleteForever(entry);
    }
    return entries.length;
  }

  Future<void> _deleteItemDir(String storagePath) async {
    final Directory dir = File(storagePath).parent;
    try {
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (error) {
      debugPrint('Luma: could not delete trash dir ${dir.path}: $error');
    }
  }

  int totalBytes(List<TrashEntryData> entries) =>
      entries.fold<int>(0, (int sum, TrashEntryData e) => sum + e.sizeBytes);
}

final Provider<TrashService> trashServiceProvider = Provider<TrashService>((Ref ref) {
  return TrashService(
    dao: ref.watch(daoProvider),
    bridge: ref.watch(platformBridgeProvider),
  );
});

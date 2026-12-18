import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:luma_gallery/data/db/app_database.dart';
import 'package:luma_gallery/data/db/luma_dao.dart';

void main() {
  test('AppDatabase migrations & LumaDao CRUD work end-to-end', () async {
    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    final LumaDao dao = LumaDao(db);

    try {
      await dao.setFavorite('asset_1', true);
      await dao.setTags('asset_1', <String>['Travel', 'Nature']);
      await dao.saveAnalysis(
        assetId: 'asset_1',
        pHash: '0123456789abcdef',
        contentHash: 'deadbeef',
        blurScore: 88.5,
      );

      final MediaMetaData? meta = await dao.metaFor('asset_1');
      expect(meta, isNotNull);
      expect(meta!.isFavorite, isTrue);
      expect(await dao.tagsFor('asset_1'), <String>['Travel', 'Nature']);
      expect(meta.pHash, '0123456789abcdef');
      expect(meta.blurScore, 88.5);

      await dao.upsertAlbumMeta(
        const AlbumMetaCompanion(
          albumId: Value<String>('cam_1'),
          name: Value<String>('Camera Roll'),
          pinned: Value<bool>(true),
          hidden: Value<bool>(false),
        ),
      );
      final List<AlbumMetaData> albums = await dao.allAlbumMeta();
      expect(albums.length, 1);
      expect(albums.first.name, 'Camera Roll');
      expect(albums.first.pinned, isTrue);

      await dao.upsertCollection(
        CollectionsCompanion.insert(
          id: 'col_1',
          name: 'Favorites Trip',
          createdAt: 1000,
        ),
      );
      await dao.addToCollection('col_1', <String>['asset_1']);
      expect(await dao.collectionAssetIds('col_1'), <String>['asset_1']);
      expect(await dao.collectionCounts(), <String, int>{'col_1': 1});

      await dao.insertTrash(
        TrashEntryCompanion.insert(
          id: 'tr_1',
          displayName: 'old.jpg',
          mimeType: 'image/jpeg',
          deletedAt: 2000,
          storagePath: '/tmp/old.bin',
        ),
      );
      expect((await dao.trashEntries()).length, 1);

      await dao.insertVault(
        VaultEntryCompanion.insert(
          id: 'v_1',
          displayName: 'secret.jpg',
          mimeType: 'image/jpeg',
          createdAt: 3000,
          encryptedPath: '/tmp/secret.luma',
        ),
      );
      expect((await dao.vaultEntries()).length, 1);

      await dao.deleteCollection('col_1');
      expect(await dao.collectionById('col_1'), isNull);
    } finally {
      await db.close();
    }
  });
}

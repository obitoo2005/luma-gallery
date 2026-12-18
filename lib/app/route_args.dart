import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:photo_manager/photo_manager.dart';

@immutable
class ViewerRouteArgs {
  const ViewerRouteArgs({
    required this.assets,
    required this.initialIndex,
    this.heroPrefix = 'luma-media',
  });

  final List<AssetEntity> assets;
  final int initialIndex;
  final String heroPrefix;
}

@immutable
class VideoRouteArgs {
  const VideoRouteArgs({
    this.asset,
    this.localFile,
    this.title,
  });

  final AssetEntity? asset;
  final File? localFile;
  final String? title;
}

@immutable
class AlbumDetailArgs {
  const AlbumDetailArgs({
    required this.albumId,
    required this.title,
  });

  final String albumId;
  final String title;
}

enum SmartCollectionKind {
  favorites,
  recent,
  screenshots,
  downloads,
  videos,
  screenRecordings,
  gifs,
  largeFiles,
  duplicates,
  similar,
  blurry,
  portraits,
  landscapes,
  onThisDay,
  memories,
}

@immutable
class SmartCollectionArgs {
  const SmartCollectionArgs({
    required this.kind,
    required this.title,
  });

  final SmartCollectionKind kind;
  final String title;
}

@immutable
class UserCollectionArgs {
  const UserCollectionArgs({
    this.collectionId,
    this.tag,
    required this.title,
  });

  final String? collectionId;
  final String? tag;
  final String title;
}

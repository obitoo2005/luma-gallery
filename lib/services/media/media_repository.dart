import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../data/settings/app_settings.dart';

enum MediaKind { all, photos, videos, gifs }

/// Query description executed directly against MediaStore where possible.
@immutable
class MediaFilterQuery {
  const MediaFilterQuery({
    this.kind = MediaKind.all,
    this.text = '',
    this.sort = SortField.date,
    this.ascending = false,
    this.extraWhere,
    this.minSizeBytes,
    this.maxSizeBytes,
    this.minDurationSeconds,
    this.minDate,
    this.maxDate,
  });

  final MediaKind kind;
  final String text;
  final SortField sort;
  final bool ascending;

  /// Trusted, app-authored SQL fragment appended with AND.
  final String? extraWhere;
  final int? minSizeBytes;
  final int? maxSizeBytes;
  final int? minDurationSeconds;
  final DateTime? minDate;
  final DateTime? maxDate;

  bool get hasCustomCriteria =>
      text.trim().isNotEmpty ||
      sort != SortField.date ||
      (extraWhere?.isNotEmpty ?? false) ||
      minSizeBytes != null ||
      maxSizeBytes != null ||
      minDurationSeconds != null ||
      minDate != null ||
      maxDate != null;

  RequestType get requestType => switch (kind) {
        MediaKind.all => RequestType.common,
        MediaKind.photos => RequestType.image,
        MediaKind.videos => RequestType.video,
        MediaKind.gifs => RequestType.image,
      };

  MediaFilterQuery copyWith({
    MediaKind? kind,
    String? text,
    SortField? sort,
    bool? ascending,
    String? extraWhere,
    int? minSizeBytes,
    int? maxSizeBytes,
    int? minDurationSeconds,
    DateTime? minDate,
    DateTime? maxDate,
  }) {
    return MediaFilterQuery(
      kind: kind ?? this.kind,
      text: text ?? this.text,
      sort: sort ?? this.sort,
      ascending: ascending ?? this.ascending,
      extraWhere: extraWhere ?? this.extraWhere,
      minSizeBytes: minSizeBytes ?? this.minSizeBytes,
      maxSizeBytes: maxSizeBytes ?? this.maxSizeBytes,
      minDurationSeconds: minDurationSeconds ?? this.minDurationSeconds,
      minDate: minDate ?? this.minDate,
      maxDate: maxDate ?? this.maxDate,
    );
  }
}

class MediaFilterQueryException implements Exception {
  MediaFilterQueryException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// All device media access funnels through this repository.
class MediaRepository {
  MediaRepository();

  AssetPathEntity? _allPath;
  List<AssetPathEntity>? _pathsCache;

  Future<PermissionState> requestPermission() async {
    try {
      return await PhotoManager.requestPermissionExtend();
    } catch (error) {
      debugPrint('Luma: permission request failed: $error');
      return PermissionState.denied;
    }
  }

  Future<void> openSettings() => PhotoManager.openSetting();

  bool get isSupported => !kIsWeb && Platform.isAndroid;

  Future<AssetPathEntity> allPath() async {
    if (_allPath != null) return _allPath!;
    final List<AssetPathEntity> paths = await PhotoManager.getAssetPathList(
      onlyAll: true,
      type: RequestType.common,
      filterOption: FilterOptionGroup(
        orders: <OrderOption>[
          const OrderOption(type: OrderOptionType.createDate, asc: false),
        ],
      ),
    );
    if (paths.isEmpty) {
      throw MediaFilterQueryException('No media library is available on this device.');
    }
    return _allPath = paths.first;
  }

  Future<List<AssetPathEntity>> albumPaths() async {
    if (_pathsCache != null) return _pathsCache!;
    final List<AssetPathEntity> paths = await PhotoManager.getAssetPathList(
      hasAll: false,
      type: RequestType.common,
      filterOption: FilterOptionGroup(
        orders: <OrderOption>[
          const OrderOption(type: OrderOptionType.createDate, asc: false),
        ],
      ),
    );
    return _pathsCache = paths;
  }

  void clearCache() {
    _allPath = null;
    _pathsCache = null;
  }

  /// Builds a path view bound to a query. On Android the plugin accepts a
  /// custom SQL filter against MediaStore columns.
  Future<AssetPathEntity> _boundPath(String? albumId, MediaFilterQuery query) async {
    String id;
    String name;
    if (albumId == null) {
      final AssetPathEntity all = await allPath();
      id = all.id;
      name = all.name;
    } else {
      id = albumId;
      name = albumId;
    }

    if (!query.hasCustomCriteria && query.kind != MediaKind.gifs) {
      return AssetPathEntity(
        id: id,
        name: name,
        albumType: 1,
        type: query.requestType,
        isAll: albumId == null,
        filterOption: FilterOptionGroup(
          orders: <OrderOption>[
            OrderOption(
              type: OrderOptionType.createDate,
              asc: query.ascending,
            ),
          ],
        ),
      );
    }

    final String where = _buildWhere(query);
    final List<OrderByItem> orderBy = _buildOrder(query);
    final CustomFilter filter = CustomFilter.sql(where: where, orderBy: orderBy)
      ..needTitle = true;
    return AssetPathEntity(
      id: id,
      name: name,
      albumType: 1,
      type: query.requestType,
      isAll: albumId == null,
      filterOption: filter,
    );
  }

  String _buildWhere(MediaFilterQuery query) {
    // Photo Manager's SQL filter runs against MediaStore columns on Android.
    const AndroidMediaColumns cols = CustomColumns.android;
    final List<String> clauses = <String>[];
    final String text = query.text.trim();
    if (text.isNotEmpty) {
      final String escaped = _escapeSql(text);
      clauses.add(
        "(${cols.title} LIKE '%$escaped%' ESCAPE '\\' OR ${cols.displayName} LIKE '%$escaped%' ESCAPE '\\')",
      );
    }
    final String? extra = query.extraWhere;
    if (extra != null && extra.isNotEmpty) {
      clauses.add('($extra)');
    }
    final int? minSize = query.minSizeBytes;
    if (minSize != null) {
      clauses.add('${cols.size} >= $minSize');
    }
    final int? maxSize = query.maxSizeBytes;
    if (maxSize != null) {
      clauses.add('${cols.size} <= $maxSize');
    }
    final int? minDuration = query.minDurationSeconds;
    if (minDuration != null) {
      clauses.add('${cols.duration} >= ${minDuration * 1000}');
    }
    // date_added is stored in seconds since the epoch.
    final DateTime? minDate = query.minDate;
    if (minDate != null) {
      final int seconds = minDate.millisecondsSinceEpoch ~/ 1000;
      clauses.add('${cols.createDate} >= $seconds');
    }
    final DateTime? maxDate = query.maxDate;
    if (maxDate != null) {
      final int seconds = maxDate.millisecondsSinceEpoch ~/ 1000;
      clauses.add('${cols.createDate} <= $seconds');
    }
    if (query.kind == MediaKind.gifs) {
      clauses.add(
        "(${cols.mimeType} = 'image/gif' OR ${cols.title} LIKE '%.gif' OR ${cols.displayName} LIKE '%.gif')",
      );
    }
    if (clauses.isEmpty) return '1 = 1';
    return clauses.join(' AND ');
  }

  String _escapeSql(String value) => value
      .replaceAll('\\', '\\\\')
      .replaceAll("'", "''")
      .replaceAll('%', '\\%')
      .replaceAll('_', '\\_');

  List<OrderByItem> _buildOrder(MediaFilterQuery query) {
    const AndroidMediaColumns cols = CustomColumns.android;
    final String column = switch (query.sort) {
      SortField.date => cols.createDate,
      SortField.name => cols.title,
      SortField.size => cols.size,
      SortField.type => cols.mimeType,
    };
    return <OrderByItem>[
      OrderByItem(column, query.ascending),
      OrderByItem(cols.createDate, false),
    ];
  }

  /// Fetches one page. [page] is zero based. Falls back to date-ordered
  /// paging if a custom filter is rejected by the device's MediaStore.
  Future<List<AssetEntity>> fetchPage({
    String? albumId,
    int page = 0,
    int pageSize = 120,
    MediaFilterQuery query = const MediaFilterQuery(),
  }) async {
    final AssetPathEntity path = await _boundPath(albumId, query);
    try {
      return await path.getAssetListPaged(page: page, size: pageSize);
    } on Exception catch (error) {
      debugPrint('Luma: custom MediaStore query failed, retrying plain: $error');
      if (!query.hasCustomCriteria && query.kind != MediaKind.gifs) rethrow;
      final AssetPathEntity plain = AssetPathEntity(
        id: path.id,
        name: path.name,
        albumType: 1,
        type: query.requestType,
        isAll: albumId == null,
        filterOption: FilterOptionGroup(
          orders: <OrderOption>[
            OrderOption(type: OrderOptionType.createDate, asc: query.ascending),
          ],
        ),
      );
      return plain.getAssetListPaged(page: page, size: pageSize);
    }
  }

  Future<int> count({
    String? albumId,
    MediaFilterQuery query = const MediaFilterQuery(),
  }) async {
    try {
      final AssetPathEntity path = await _boundPath(albumId, query);
      return await path.assetCountAsync;
    } on Exception {
      return 0;
    }
  }

  Future<List<AssetEntity>> fetchRange({
    String? albumId,
    int start = 0,
    int end = 200,
    MediaFilterQuery query = const MediaFilterQuery(),
  }) async {
    final AssetPathEntity path = await _boundPath(albumId, query);
    try {
      return await path.getAssetListRange(start: start, end: end);
    } on Exception {
      return path.getAssetListPaged(page: 0, size: (end - start).clamp(1, 500));
    }
  }

  /// Loads every matching asset. Used by scans and batch operations; callers
  /// should iterate pages where possible to keep memory bounded.
  Future<List<AssetEntity>> fetchAll({
    String? albumId,
    MediaFilterQuery query = const MediaFilterQuery(),
    int pageSize = 400,
    int? cap,
  }) async {
    final List<AssetEntity> result = <AssetEntity>[];
    int page = 0;
    while (true) {
      final List<AssetEntity> chunk = await fetchPage(
        albumId: albumId,
        page: page,
        pageSize: pageSize,
        query: query,
      );
      if (chunk.isEmpty) break;
      result.addAll(chunk);
      if (chunk.length < pageSize) break;
      if (cap != null && result.length >= cap) break;
      page++;
      if (page > 5000) break; // hard safety bound
    }
    return result;
  }

  /// Refreshes a single asset from MediaStore after mutations.
  Future<AssetEntity?> refreshAsset(String id) async {
    try {
      return await AssetEntity.fromId(id);
    } catch (_) {
      return null;
    }
  }

  /// Starts MediaStore change notifications. Callback receives no payload
  /// details; callers should refresh their queries.
  void startObserving(void Function() onChange) {
    try {
      PhotoManager.addChangeCallback((_) => onChange());
      PhotoManager.startChangeNotify();
    } catch (error) {
      debugPrint('Luma: change notifications unavailable: $error');
    }
  }
}

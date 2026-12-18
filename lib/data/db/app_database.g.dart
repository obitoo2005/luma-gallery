// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $MediaMetaTable extends MediaMeta
    with TableInfo<$MediaMetaTable, MediaMetaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MediaMetaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _assetIdMeta = const VerificationMeta(
    'assetId',
  );
  @override
  late final GeneratedColumn<String> assetId = GeneratedColumn<String>(
    'asset_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isFavoriteMeta = const VerificationMeta(
    'isFavorite',
  );
  @override
  late final GeneratedColumn<bool> isFavorite = GeneratedColumn<bool>(
    'is_favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_favorite" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _tagsMeta = const VerificationMeta('tags');
  @override
  late final GeneratedColumn<String> tags = GeneratedColumn<String>(
    'tags',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _pHashMeta = const VerificationMeta('pHash');
  @override
  late final GeneratedColumn<String> pHash = GeneratedColumn<String>(
    'p_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contentHashMeta = const VerificationMeta(
    'contentHash',
  );
  @override
  late final GeneratedColumn<String> contentHash = GeneratedColumn<String>(
    'content_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _blurScoreMeta = const VerificationMeta(
    'blurScore',
  );
  @override
  late final GeneratedColumn<double> blurScore = GeneratedColumn<double>(
    'blur_score',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dominantColorMeta = const VerificationMeta(
    'dominantColor',
  );
  @override
  late final GeneratedColumn<int> dominantColor = GeneratedColumn<int>(
    'dominant_color',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dateAddedMeta = const VerificationMeta(
    'dateAdded',
  );
  @override
  late final GeneratedColumn<int> dateAdded = GeneratedColumn<int>(
    'date_added',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scanVersionMeta = const VerificationMeta(
    'scanVersion',
  );
  @override
  late final GeneratedColumn<int> scanVersion = GeneratedColumn<int>(
    'scan_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    assetId,
    isFavorite,
    tags,
    pHash,
    contentHash,
    blurScore,
    dominantColor,
    width,
    height,
    sizeBytes,
    title,
    mimeType,
    dateAdded,
    durationMs,
    scanVersion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'media_meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<MediaMetaData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('asset_id')) {
      context.handle(
        _assetIdMeta,
        assetId.isAcceptableOrUnknown(data['asset_id']!, _assetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_assetIdMeta);
    }
    if (data.containsKey('is_favorite')) {
      context.handle(
        _isFavoriteMeta,
        isFavorite.isAcceptableOrUnknown(data['is_favorite']!, _isFavoriteMeta),
      );
    }
    if (data.containsKey('tags')) {
      context.handle(
        _tagsMeta,
        tags.isAcceptableOrUnknown(data['tags']!, _tagsMeta),
      );
    }
    if (data.containsKey('p_hash')) {
      context.handle(
        _pHashMeta,
        pHash.isAcceptableOrUnknown(data['p_hash']!, _pHashMeta),
      );
    }
    if (data.containsKey('content_hash')) {
      context.handle(
        _contentHashMeta,
        contentHash.isAcceptableOrUnknown(
          data['content_hash']!,
          _contentHashMeta,
        ),
      );
    }
    if (data.containsKey('blur_score')) {
      context.handle(
        _blurScoreMeta,
        blurScore.isAcceptableOrUnknown(data['blur_score']!, _blurScoreMeta),
      );
    }
    if (data.containsKey('dominant_color')) {
      context.handle(
        _dominantColorMeta,
        dominantColor.isAcceptableOrUnknown(
          data['dominant_color']!,
          _dominantColorMeta,
        ),
      );
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    }
    if (data.containsKey('date_added')) {
      context.handle(
        _dateAddedMeta,
        dateAdded.isAcceptableOrUnknown(data['date_added']!, _dateAddedMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('scan_version')) {
      context.handle(
        _scanVersionMeta,
        scanVersion.isAcceptableOrUnknown(
          data['scan_version']!,
          _scanVersionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {assetId};
  @override
  MediaMetaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MediaMetaData(
      assetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}asset_id'],
      )!,
      isFavorite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_favorite'],
      )!,
      tags: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags'],
      )!,
      pHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}p_hash'],
      ),
      contentHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_hash'],
      ),
      blurScore: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}blur_score'],
      ),
      dominantColor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dominant_color'],
      ),
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}width'],
      ),
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      ),
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      ),
      dateAdded: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}date_added'],
      ),
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      ),
      scanVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}scan_version'],
      )!,
    );
  }

  @override
  $MediaMetaTable createAlias(String alias) {
    return $MediaMetaTable(attachedDatabase, alias);
  }
}

class MediaMetaData extends DataClass implements Insertable<MediaMetaData> {
  final String assetId;
  final bool isFavorite;
  final String tags;
  final String? pHash;
  final String? contentHash;
  final double? blurScore;
  final int? dominantColor;
  final int? width;
  final int? height;
  final int? sizeBytes;
  final String? title;
  final String? mimeType;
  final int? dateAdded;
  final int? durationMs;
  final int scanVersion;
  const MediaMetaData({
    required this.assetId,
    required this.isFavorite,
    required this.tags,
    this.pHash,
    this.contentHash,
    this.blurScore,
    this.dominantColor,
    this.width,
    this.height,
    this.sizeBytes,
    this.title,
    this.mimeType,
    this.dateAdded,
    this.durationMs,
    required this.scanVersion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['asset_id'] = Variable<String>(assetId);
    map['is_favorite'] = Variable<bool>(isFavorite);
    map['tags'] = Variable<String>(tags);
    if (!nullToAbsent || pHash != null) {
      map['p_hash'] = Variable<String>(pHash);
    }
    if (!nullToAbsent || contentHash != null) {
      map['content_hash'] = Variable<String>(contentHash);
    }
    if (!nullToAbsent || blurScore != null) {
      map['blur_score'] = Variable<double>(blurScore);
    }
    if (!nullToAbsent || dominantColor != null) {
      map['dominant_color'] = Variable<int>(dominantColor);
    }
    if (!nullToAbsent || width != null) {
      map['width'] = Variable<int>(width);
    }
    if (!nullToAbsent || height != null) {
      map['height'] = Variable<int>(height);
    }
    if (!nullToAbsent || sizeBytes != null) {
      map['size_bytes'] = Variable<int>(sizeBytes);
    }
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    if (!nullToAbsent || mimeType != null) {
      map['mime_type'] = Variable<String>(mimeType);
    }
    if (!nullToAbsent || dateAdded != null) {
      map['date_added'] = Variable<int>(dateAdded);
    }
    if (!nullToAbsent || durationMs != null) {
      map['duration_ms'] = Variable<int>(durationMs);
    }
    map['scan_version'] = Variable<int>(scanVersion);
    return map;
  }

  MediaMetaCompanion toCompanion(bool nullToAbsent) {
    return MediaMetaCompanion(
      assetId: Value(assetId),
      isFavorite: Value(isFavorite),
      tags: Value(tags),
      pHash: pHash == null && nullToAbsent
          ? const Value.absent()
          : Value(pHash),
      contentHash: contentHash == null && nullToAbsent
          ? const Value.absent()
          : Value(contentHash),
      blurScore: blurScore == null && nullToAbsent
          ? const Value.absent()
          : Value(blurScore),
      dominantColor: dominantColor == null && nullToAbsent
          ? const Value.absent()
          : Value(dominantColor),
      width: width == null && nullToAbsent
          ? const Value.absent()
          : Value(width),
      height: height == null && nullToAbsent
          ? const Value.absent()
          : Value(height),
      sizeBytes: sizeBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(sizeBytes),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      mimeType: mimeType == null && nullToAbsent
          ? const Value.absent()
          : Value(mimeType),
      dateAdded: dateAdded == null && nullToAbsent
          ? const Value.absent()
          : Value(dateAdded),
      durationMs: durationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMs),
      scanVersion: Value(scanVersion),
    );
  }

  factory MediaMetaData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MediaMetaData(
      assetId: serializer.fromJson<String>(json['assetId']),
      isFavorite: serializer.fromJson<bool>(json['isFavorite']),
      tags: serializer.fromJson<String>(json['tags']),
      pHash: serializer.fromJson<String?>(json['pHash']),
      contentHash: serializer.fromJson<String?>(json['contentHash']),
      blurScore: serializer.fromJson<double?>(json['blurScore']),
      dominantColor: serializer.fromJson<int?>(json['dominantColor']),
      width: serializer.fromJson<int?>(json['width']),
      height: serializer.fromJson<int?>(json['height']),
      sizeBytes: serializer.fromJson<int?>(json['sizeBytes']),
      title: serializer.fromJson<String?>(json['title']),
      mimeType: serializer.fromJson<String?>(json['mimeType']),
      dateAdded: serializer.fromJson<int?>(json['dateAdded']),
      durationMs: serializer.fromJson<int?>(json['durationMs']),
      scanVersion: serializer.fromJson<int>(json['scanVersion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'assetId': serializer.toJson<String>(assetId),
      'isFavorite': serializer.toJson<bool>(isFavorite),
      'tags': serializer.toJson<String>(tags),
      'pHash': serializer.toJson<String?>(pHash),
      'contentHash': serializer.toJson<String?>(contentHash),
      'blurScore': serializer.toJson<double?>(blurScore),
      'dominantColor': serializer.toJson<int?>(dominantColor),
      'width': serializer.toJson<int?>(width),
      'height': serializer.toJson<int?>(height),
      'sizeBytes': serializer.toJson<int?>(sizeBytes),
      'title': serializer.toJson<String?>(title),
      'mimeType': serializer.toJson<String?>(mimeType),
      'dateAdded': serializer.toJson<int?>(dateAdded),
      'durationMs': serializer.toJson<int?>(durationMs),
      'scanVersion': serializer.toJson<int>(scanVersion),
    };
  }

  MediaMetaData copyWith({
    String? assetId,
    bool? isFavorite,
    String? tags,
    Value<String?> pHash = const Value.absent(),
    Value<String?> contentHash = const Value.absent(),
    Value<double?> blurScore = const Value.absent(),
    Value<int?> dominantColor = const Value.absent(),
    Value<int?> width = const Value.absent(),
    Value<int?> height = const Value.absent(),
    Value<int?> sizeBytes = const Value.absent(),
    Value<String?> title = const Value.absent(),
    Value<String?> mimeType = const Value.absent(),
    Value<int?> dateAdded = const Value.absent(),
    Value<int?> durationMs = const Value.absent(),
    int? scanVersion,
  }) => MediaMetaData(
    assetId: assetId ?? this.assetId,
    isFavorite: isFavorite ?? this.isFavorite,
    tags: tags ?? this.tags,
    pHash: pHash.present ? pHash.value : this.pHash,
    contentHash: contentHash.present ? contentHash.value : this.contentHash,
    blurScore: blurScore.present ? blurScore.value : this.blurScore,
    dominantColor: dominantColor.present
        ? dominantColor.value
        : this.dominantColor,
    width: width.present ? width.value : this.width,
    height: height.present ? height.value : this.height,
    sizeBytes: sizeBytes.present ? sizeBytes.value : this.sizeBytes,
    title: title.present ? title.value : this.title,
    mimeType: mimeType.present ? mimeType.value : this.mimeType,
    dateAdded: dateAdded.present ? dateAdded.value : this.dateAdded,
    durationMs: durationMs.present ? durationMs.value : this.durationMs,
    scanVersion: scanVersion ?? this.scanVersion,
  );
  MediaMetaData copyWithCompanion(MediaMetaCompanion data) {
    return MediaMetaData(
      assetId: data.assetId.present ? data.assetId.value : this.assetId,
      isFavorite: data.isFavorite.present
          ? data.isFavorite.value
          : this.isFavorite,
      tags: data.tags.present ? data.tags.value : this.tags,
      pHash: data.pHash.present ? data.pHash.value : this.pHash,
      contentHash: data.contentHash.present
          ? data.contentHash.value
          : this.contentHash,
      blurScore: data.blurScore.present ? data.blurScore.value : this.blurScore,
      dominantColor: data.dominantColor.present
          ? data.dominantColor.value
          : this.dominantColor,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      title: data.title.present ? data.title.value : this.title,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      dateAdded: data.dateAdded.present ? data.dateAdded.value : this.dateAdded,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      scanVersion: data.scanVersion.present
          ? data.scanVersion.value
          : this.scanVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MediaMetaData(')
          ..write('assetId: $assetId, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('tags: $tags, ')
          ..write('pHash: $pHash, ')
          ..write('contentHash: $contentHash, ')
          ..write('blurScore: $blurScore, ')
          ..write('dominantColor: $dominantColor, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('title: $title, ')
          ..write('mimeType: $mimeType, ')
          ..write('dateAdded: $dateAdded, ')
          ..write('durationMs: $durationMs, ')
          ..write('scanVersion: $scanVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    assetId,
    isFavorite,
    tags,
    pHash,
    contentHash,
    blurScore,
    dominantColor,
    width,
    height,
    sizeBytes,
    title,
    mimeType,
    dateAdded,
    durationMs,
    scanVersion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MediaMetaData &&
          other.assetId == this.assetId &&
          other.isFavorite == this.isFavorite &&
          other.tags == this.tags &&
          other.pHash == this.pHash &&
          other.contentHash == this.contentHash &&
          other.blurScore == this.blurScore &&
          other.dominantColor == this.dominantColor &&
          other.width == this.width &&
          other.height == this.height &&
          other.sizeBytes == this.sizeBytes &&
          other.title == this.title &&
          other.mimeType == this.mimeType &&
          other.dateAdded == this.dateAdded &&
          other.durationMs == this.durationMs &&
          other.scanVersion == this.scanVersion);
}

class MediaMetaCompanion extends UpdateCompanion<MediaMetaData> {
  final Value<String> assetId;
  final Value<bool> isFavorite;
  final Value<String> tags;
  final Value<String?> pHash;
  final Value<String?> contentHash;
  final Value<double?> blurScore;
  final Value<int?> dominantColor;
  final Value<int?> width;
  final Value<int?> height;
  final Value<int?> sizeBytes;
  final Value<String?> title;
  final Value<String?> mimeType;
  final Value<int?> dateAdded;
  final Value<int?> durationMs;
  final Value<int> scanVersion;
  final Value<int> rowid;
  const MediaMetaCompanion({
    this.assetId = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.tags = const Value.absent(),
    this.pHash = const Value.absent(),
    this.contentHash = const Value.absent(),
    this.blurScore = const Value.absent(),
    this.dominantColor = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.title = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.dateAdded = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.scanVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MediaMetaCompanion.insert({
    required String assetId,
    this.isFavorite = const Value.absent(),
    this.tags = const Value.absent(),
    this.pHash = const Value.absent(),
    this.contentHash = const Value.absent(),
    this.blurScore = const Value.absent(),
    this.dominantColor = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.title = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.dateAdded = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.scanVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : assetId = Value(assetId);
  static Insertable<MediaMetaData> custom({
    Expression<String>? assetId,
    Expression<bool>? isFavorite,
    Expression<String>? tags,
    Expression<String>? pHash,
    Expression<String>? contentHash,
    Expression<double>? blurScore,
    Expression<int>? dominantColor,
    Expression<int>? width,
    Expression<int>? height,
    Expression<int>? sizeBytes,
    Expression<String>? title,
    Expression<String>? mimeType,
    Expression<int>? dateAdded,
    Expression<int>? durationMs,
    Expression<int>? scanVersion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (assetId != null) 'asset_id': assetId,
      if (isFavorite != null) 'is_favorite': isFavorite,
      if (tags != null) 'tags': tags,
      if (pHash != null) 'p_hash': pHash,
      if (contentHash != null) 'content_hash': contentHash,
      if (blurScore != null) 'blur_score': blurScore,
      if (dominantColor != null) 'dominant_color': dominantColor,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (title != null) 'title': title,
      if (mimeType != null) 'mime_type': mimeType,
      if (dateAdded != null) 'date_added': dateAdded,
      if (durationMs != null) 'duration_ms': durationMs,
      if (scanVersion != null) 'scan_version': scanVersion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MediaMetaCompanion copyWith({
    Value<String>? assetId,
    Value<bool>? isFavorite,
    Value<String>? tags,
    Value<String?>? pHash,
    Value<String?>? contentHash,
    Value<double?>? blurScore,
    Value<int?>? dominantColor,
    Value<int?>? width,
    Value<int?>? height,
    Value<int?>? sizeBytes,
    Value<String?>? title,
    Value<String?>? mimeType,
    Value<int?>? dateAdded,
    Value<int?>? durationMs,
    Value<int>? scanVersion,
    Value<int>? rowid,
  }) {
    return MediaMetaCompanion(
      assetId: assetId ?? this.assetId,
      isFavorite: isFavorite ?? this.isFavorite,
      tags: tags ?? this.tags,
      pHash: pHash ?? this.pHash,
      contentHash: contentHash ?? this.contentHash,
      blurScore: blurScore ?? this.blurScore,
      dominantColor: dominantColor ?? this.dominantColor,
      width: width ?? this.width,
      height: height ?? this.height,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      title: title ?? this.title,
      mimeType: mimeType ?? this.mimeType,
      dateAdded: dateAdded ?? this.dateAdded,
      durationMs: durationMs ?? this.durationMs,
      scanVersion: scanVersion ?? this.scanVersion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (assetId.present) {
      map['asset_id'] = Variable<String>(assetId.value);
    }
    if (isFavorite.present) {
      map['is_favorite'] = Variable<bool>(isFavorite.value);
    }
    if (tags.present) {
      map['tags'] = Variable<String>(tags.value);
    }
    if (pHash.present) {
      map['p_hash'] = Variable<String>(pHash.value);
    }
    if (contentHash.present) {
      map['content_hash'] = Variable<String>(contentHash.value);
    }
    if (blurScore.present) {
      map['blur_score'] = Variable<double>(blurScore.value);
    }
    if (dominantColor.present) {
      map['dominant_color'] = Variable<int>(dominantColor.value);
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (dateAdded.present) {
      map['date_added'] = Variable<int>(dateAdded.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (scanVersion.present) {
      map['scan_version'] = Variable<int>(scanVersion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MediaMetaCompanion(')
          ..write('assetId: $assetId, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('tags: $tags, ')
          ..write('pHash: $pHash, ')
          ..write('contentHash: $contentHash, ')
          ..write('blurScore: $blurScore, ')
          ..write('dominantColor: $dominantColor, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('title: $title, ')
          ..write('mimeType: $mimeType, ')
          ..write('dateAdded: $dateAdded, ')
          ..write('durationMs: $durationMs, ')
          ..write('scanVersion: $scanVersion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AlbumMetaTable extends AlbumMeta
    with TableInfo<$AlbumMetaTable, AlbumMetaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AlbumMetaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _albumIdMeta = const VerificationMeta(
    'albumId',
  );
  @override
  late final GeneratedColumn<String> albumId = GeneratedColumn<String>(
    'album_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _pinnedMeta = const VerificationMeta('pinned');
  @override
  late final GeneratedColumn<bool> pinned = GeneratedColumn<bool>(
    'pinned',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("pinned" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hiddenMeta = const VerificationMeta('hidden');
  @override
  late final GeneratedColumn<bool> hidden = GeneratedColumn<bool>(
    'hidden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hidden" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sortIndexMeta = const VerificationMeta(
    'sortIndex',
  );
  @override
  late final GeneratedColumn<int> sortIndex = GeneratedColumn<int>(
    'sort_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _coverAssetIdMeta = const VerificationMeta(
    'coverAssetId',
  );
  @override
  late final GeneratedColumn<String> coverAssetId = GeneratedColumn<String>(
    'cover_asset_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    albumId,
    name,
    pinned,
    hidden,
    sortIndex,
    coverAssetId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'album_meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<AlbumMetaData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('album_id')) {
      context.handle(
        _albumIdMeta,
        albumId.isAcceptableOrUnknown(data['album_id']!, _albumIdMeta),
      );
    } else if (isInserting) {
      context.missing(_albumIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('pinned')) {
      context.handle(
        _pinnedMeta,
        pinned.isAcceptableOrUnknown(data['pinned']!, _pinnedMeta),
      );
    }
    if (data.containsKey('hidden')) {
      context.handle(
        _hiddenMeta,
        hidden.isAcceptableOrUnknown(data['hidden']!, _hiddenMeta),
      );
    }
    if (data.containsKey('sort_index')) {
      context.handle(
        _sortIndexMeta,
        sortIndex.isAcceptableOrUnknown(data['sort_index']!, _sortIndexMeta),
      );
    }
    if (data.containsKey('cover_asset_id')) {
      context.handle(
        _coverAssetIdMeta,
        coverAssetId.isAcceptableOrUnknown(
          data['cover_asset_id']!,
          _coverAssetIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {albumId};
  @override
  AlbumMetaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AlbumMetaData(
      albumId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}album_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      pinned: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}pinned'],
      )!,
      hidden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hidden'],
      )!,
      sortIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_index'],
      )!,
      coverAssetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_asset_id'],
      ),
    );
  }

  @override
  $AlbumMetaTable createAlias(String alias) {
    return $AlbumMetaTable(attachedDatabase, alias);
  }
}

class AlbumMetaData extends DataClass implements Insertable<AlbumMetaData> {
  final String albumId;
  final String name;
  final bool pinned;
  final bool hidden;
  final int sortIndex;
  final String? coverAssetId;
  const AlbumMetaData({
    required this.albumId,
    required this.name,
    required this.pinned,
    required this.hidden,
    required this.sortIndex,
    this.coverAssetId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['album_id'] = Variable<String>(albumId);
    map['name'] = Variable<String>(name);
    map['pinned'] = Variable<bool>(pinned);
    map['hidden'] = Variable<bool>(hidden);
    map['sort_index'] = Variable<int>(sortIndex);
    if (!nullToAbsent || coverAssetId != null) {
      map['cover_asset_id'] = Variable<String>(coverAssetId);
    }
    return map;
  }

  AlbumMetaCompanion toCompanion(bool nullToAbsent) {
    return AlbumMetaCompanion(
      albumId: Value(albumId),
      name: Value(name),
      pinned: Value(pinned),
      hidden: Value(hidden),
      sortIndex: Value(sortIndex),
      coverAssetId: coverAssetId == null && nullToAbsent
          ? const Value.absent()
          : Value(coverAssetId),
    );
  }

  factory AlbumMetaData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AlbumMetaData(
      albumId: serializer.fromJson<String>(json['albumId']),
      name: serializer.fromJson<String>(json['name']),
      pinned: serializer.fromJson<bool>(json['pinned']),
      hidden: serializer.fromJson<bool>(json['hidden']),
      sortIndex: serializer.fromJson<int>(json['sortIndex']),
      coverAssetId: serializer.fromJson<String?>(json['coverAssetId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'albumId': serializer.toJson<String>(albumId),
      'name': serializer.toJson<String>(name),
      'pinned': serializer.toJson<bool>(pinned),
      'hidden': serializer.toJson<bool>(hidden),
      'sortIndex': serializer.toJson<int>(sortIndex),
      'coverAssetId': serializer.toJson<String?>(coverAssetId),
    };
  }

  AlbumMetaData copyWith({
    String? albumId,
    String? name,
    bool? pinned,
    bool? hidden,
    int? sortIndex,
    Value<String?> coverAssetId = const Value.absent(),
  }) => AlbumMetaData(
    albumId: albumId ?? this.albumId,
    name: name ?? this.name,
    pinned: pinned ?? this.pinned,
    hidden: hidden ?? this.hidden,
    sortIndex: sortIndex ?? this.sortIndex,
    coverAssetId: coverAssetId.present ? coverAssetId.value : this.coverAssetId,
  );
  AlbumMetaData copyWithCompanion(AlbumMetaCompanion data) {
    return AlbumMetaData(
      albumId: data.albumId.present ? data.albumId.value : this.albumId,
      name: data.name.present ? data.name.value : this.name,
      pinned: data.pinned.present ? data.pinned.value : this.pinned,
      hidden: data.hidden.present ? data.hidden.value : this.hidden,
      sortIndex: data.sortIndex.present ? data.sortIndex.value : this.sortIndex,
      coverAssetId: data.coverAssetId.present
          ? data.coverAssetId.value
          : this.coverAssetId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AlbumMetaData(')
          ..write('albumId: $albumId, ')
          ..write('name: $name, ')
          ..write('pinned: $pinned, ')
          ..write('hidden: $hidden, ')
          ..write('sortIndex: $sortIndex, ')
          ..write('coverAssetId: $coverAssetId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(albumId, name, pinned, hidden, sortIndex, coverAssetId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AlbumMetaData &&
          other.albumId == this.albumId &&
          other.name == this.name &&
          other.pinned == this.pinned &&
          other.hidden == this.hidden &&
          other.sortIndex == this.sortIndex &&
          other.coverAssetId == this.coverAssetId);
}

class AlbumMetaCompanion extends UpdateCompanion<AlbumMetaData> {
  final Value<String> albumId;
  final Value<String> name;
  final Value<bool> pinned;
  final Value<bool> hidden;
  final Value<int> sortIndex;
  final Value<String?> coverAssetId;
  final Value<int> rowid;
  const AlbumMetaCompanion({
    this.albumId = const Value.absent(),
    this.name = const Value.absent(),
    this.pinned = const Value.absent(),
    this.hidden = const Value.absent(),
    this.sortIndex = const Value.absent(),
    this.coverAssetId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AlbumMetaCompanion.insert({
    required String albumId,
    this.name = const Value.absent(),
    this.pinned = const Value.absent(),
    this.hidden = const Value.absent(),
    this.sortIndex = const Value.absent(),
    this.coverAssetId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : albumId = Value(albumId);
  static Insertable<AlbumMetaData> custom({
    Expression<String>? albumId,
    Expression<String>? name,
    Expression<bool>? pinned,
    Expression<bool>? hidden,
    Expression<int>? sortIndex,
    Expression<String>? coverAssetId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (albumId != null) 'album_id': albumId,
      if (name != null) 'name': name,
      if (pinned != null) 'pinned': pinned,
      if (hidden != null) 'hidden': hidden,
      if (sortIndex != null) 'sort_index': sortIndex,
      if (coverAssetId != null) 'cover_asset_id': coverAssetId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AlbumMetaCompanion copyWith({
    Value<String>? albumId,
    Value<String>? name,
    Value<bool>? pinned,
    Value<bool>? hidden,
    Value<int>? sortIndex,
    Value<String?>? coverAssetId,
    Value<int>? rowid,
  }) {
    return AlbumMetaCompanion(
      albumId: albumId ?? this.albumId,
      name: name ?? this.name,
      pinned: pinned ?? this.pinned,
      hidden: hidden ?? this.hidden,
      sortIndex: sortIndex ?? this.sortIndex,
      coverAssetId: coverAssetId ?? this.coverAssetId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (albumId.present) {
      map['album_id'] = Variable<String>(albumId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (pinned.present) {
      map['pinned'] = Variable<bool>(pinned.value);
    }
    if (hidden.present) {
      map['hidden'] = Variable<bool>(hidden.value);
    }
    if (sortIndex.present) {
      map['sort_index'] = Variable<int>(sortIndex.value);
    }
    if (coverAssetId.present) {
      map['cover_asset_id'] = Variable<String>(coverAssetId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AlbumMetaCompanion(')
          ..write('albumId: $albumId, ')
          ..write('name: $name, ')
          ..write('pinned: $pinned, ')
          ..write('hidden: $hidden, ')
          ..write('sortIndex: $sortIndex, ')
          ..write('coverAssetId: $coverAssetId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TrashEntryTable extends TrashEntry
    with TableInfo<$TrashEntryTable, TrashEntryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrashEntryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _originalAssetIdMeta = const VerificationMeta(
    'originalAssetId',
  );
  @override
  late final GeneratedColumn<String> originalAssetId = GeneratedColumn<String>(
    'original_asset_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isVideoMeta = const VerificationMeta(
    'isVideo',
  );
  @override
  late final GeneratedColumn<bool> isVideo = GeneratedColumn<bool>(
    'is_video',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_video" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _storagePathMeta = const VerificationMeta(
    'storagePath',
  );
  @override
  late final GeneratedColumn<String> storagePath = GeneratedColumn<String>(
    'storage_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    originalAssetId,
    displayName,
    mimeType,
    isVideo,
    sizeBytes,
    deletedAt,
    storagePath,
    width,
    height,
    durationMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'trash_entry';
  @override
  VerificationContext validateIntegrity(
    Insertable<TrashEntryData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('original_asset_id')) {
      context.handle(
        _originalAssetIdMeta,
        originalAssetId.isAcceptableOrUnknown(
          data['original_asset_id']!,
          _originalAssetIdMeta,
        ),
      );
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_mimeTypeMeta);
    }
    if (data.containsKey('is_video')) {
      context.handle(
        _isVideoMeta,
        isVideo.isAcceptableOrUnknown(data['is_video']!, _isVideoMeta),
      );
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_deletedAtMeta);
    }
    if (data.containsKey('storage_path')) {
      context.handle(
        _storagePathMeta,
        storagePath.isAcceptableOrUnknown(
          data['storage_path']!,
          _storagePathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_storagePathMeta);
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TrashEntryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrashEntryData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      originalAssetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}original_asset_id'],
      ),
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      )!,
      isVideo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_video'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      )!,
      storagePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}storage_path'],
      )!,
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}width'],
      ),
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      ),
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      ),
    );
  }

  @override
  $TrashEntryTable createAlias(String alias) {
    return $TrashEntryTable(attachedDatabase, alias);
  }
}

class TrashEntryData extends DataClass implements Insertable<TrashEntryData> {
  final String id;
  final String? originalAssetId;
  final String displayName;
  final String mimeType;
  final bool isVideo;
  final int sizeBytes;
  final int deletedAt;
  final String storagePath;
  final int? width;
  final int? height;
  final int? durationMs;
  const TrashEntryData({
    required this.id,
    this.originalAssetId,
    required this.displayName,
    required this.mimeType,
    required this.isVideo,
    required this.sizeBytes,
    required this.deletedAt,
    required this.storagePath,
    this.width,
    this.height,
    this.durationMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || originalAssetId != null) {
      map['original_asset_id'] = Variable<String>(originalAssetId);
    }
    map['display_name'] = Variable<String>(displayName);
    map['mime_type'] = Variable<String>(mimeType);
    map['is_video'] = Variable<bool>(isVideo);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['deleted_at'] = Variable<int>(deletedAt);
    map['storage_path'] = Variable<String>(storagePath);
    if (!nullToAbsent || width != null) {
      map['width'] = Variable<int>(width);
    }
    if (!nullToAbsent || height != null) {
      map['height'] = Variable<int>(height);
    }
    if (!nullToAbsent || durationMs != null) {
      map['duration_ms'] = Variable<int>(durationMs);
    }
    return map;
  }

  TrashEntryCompanion toCompanion(bool nullToAbsent) {
    return TrashEntryCompanion(
      id: Value(id),
      originalAssetId: originalAssetId == null && nullToAbsent
          ? const Value.absent()
          : Value(originalAssetId),
      displayName: Value(displayName),
      mimeType: Value(mimeType),
      isVideo: Value(isVideo),
      sizeBytes: Value(sizeBytes),
      deletedAt: Value(deletedAt),
      storagePath: Value(storagePath),
      width: width == null && nullToAbsent
          ? const Value.absent()
          : Value(width),
      height: height == null && nullToAbsent
          ? const Value.absent()
          : Value(height),
      durationMs: durationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMs),
    );
  }

  factory TrashEntryData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrashEntryData(
      id: serializer.fromJson<String>(json['id']),
      originalAssetId: serializer.fromJson<String?>(json['originalAssetId']),
      displayName: serializer.fromJson<String>(json['displayName']),
      mimeType: serializer.fromJson<String>(json['mimeType']),
      isVideo: serializer.fromJson<bool>(json['isVideo']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      deletedAt: serializer.fromJson<int>(json['deletedAt']),
      storagePath: serializer.fromJson<String>(json['storagePath']),
      width: serializer.fromJson<int?>(json['width']),
      height: serializer.fromJson<int?>(json['height']),
      durationMs: serializer.fromJson<int?>(json['durationMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'originalAssetId': serializer.toJson<String?>(originalAssetId),
      'displayName': serializer.toJson<String>(displayName),
      'mimeType': serializer.toJson<String>(mimeType),
      'isVideo': serializer.toJson<bool>(isVideo),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'deletedAt': serializer.toJson<int>(deletedAt),
      'storagePath': serializer.toJson<String>(storagePath),
      'width': serializer.toJson<int?>(width),
      'height': serializer.toJson<int?>(height),
      'durationMs': serializer.toJson<int?>(durationMs),
    };
  }

  TrashEntryData copyWith({
    String? id,
    Value<String?> originalAssetId = const Value.absent(),
    String? displayName,
    String? mimeType,
    bool? isVideo,
    int? sizeBytes,
    int? deletedAt,
    String? storagePath,
    Value<int?> width = const Value.absent(),
    Value<int?> height = const Value.absent(),
    Value<int?> durationMs = const Value.absent(),
  }) => TrashEntryData(
    id: id ?? this.id,
    originalAssetId: originalAssetId.present
        ? originalAssetId.value
        : this.originalAssetId,
    displayName: displayName ?? this.displayName,
    mimeType: mimeType ?? this.mimeType,
    isVideo: isVideo ?? this.isVideo,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    deletedAt: deletedAt ?? this.deletedAt,
    storagePath: storagePath ?? this.storagePath,
    width: width.present ? width.value : this.width,
    height: height.present ? height.value : this.height,
    durationMs: durationMs.present ? durationMs.value : this.durationMs,
  );
  TrashEntryData copyWithCompanion(TrashEntryCompanion data) {
    return TrashEntryData(
      id: data.id.present ? data.id.value : this.id,
      originalAssetId: data.originalAssetId.present
          ? data.originalAssetId.value
          : this.originalAssetId,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      isVideo: data.isVideo.present ? data.isVideo.value : this.isVideo,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      storagePath: data.storagePath.present
          ? data.storagePath.value
          : this.storagePath,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrashEntryData(')
          ..write('id: $id, ')
          ..write('originalAssetId: $originalAssetId, ')
          ..write('displayName: $displayName, ')
          ..write('mimeType: $mimeType, ')
          ..write('isVideo: $isVideo, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('storagePath: $storagePath, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('durationMs: $durationMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    originalAssetId,
    displayName,
    mimeType,
    isVideo,
    sizeBytes,
    deletedAt,
    storagePath,
    width,
    height,
    durationMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrashEntryData &&
          other.id == this.id &&
          other.originalAssetId == this.originalAssetId &&
          other.displayName == this.displayName &&
          other.mimeType == this.mimeType &&
          other.isVideo == this.isVideo &&
          other.sizeBytes == this.sizeBytes &&
          other.deletedAt == this.deletedAt &&
          other.storagePath == this.storagePath &&
          other.width == this.width &&
          other.height == this.height &&
          other.durationMs == this.durationMs);
}

class TrashEntryCompanion extends UpdateCompanion<TrashEntryData> {
  final Value<String> id;
  final Value<String?> originalAssetId;
  final Value<String> displayName;
  final Value<String> mimeType;
  final Value<bool> isVideo;
  final Value<int> sizeBytes;
  final Value<int> deletedAt;
  final Value<String> storagePath;
  final Value<int?> width;
  final Value<int?> height;
  final Value<int?> durationMs;
  final Value<int> rowid;
  const TrashEntryCompanion({
    this.id = const Value.absent(),
    this.originalAssetId = const Value.absent(),
    this.displayName = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.isVideo = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.storagePath = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TrashEntryCompanion.insert({
    required String id,
    this.originalAssetId = const Value.absent(),
    required String displayName,
    required String mimeType,
    this.isVideo = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    required int deletedAt,
    required String storagePath,
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       displayName = Value(displayName),
       mimeType = Value(mimeType),
       deletedAt = Value(deletedAt),
       storagePath = Value(storagePath);
  static Insertable<TrashEntryData> custom({
    Expression<String>? id,
    Expression<String>? originalAssetId,
    Expression<String>? displayName,
    Expression<String>? mimeType,
    Expression<bool>? isVideo,
    Expression<int>? sizeBytes,
    Expression<int>? deletedAt,
    Expression<String>? storagePath,
    Expression<int>? width,
    Expression<int>? height,
    Expression<int>? durationMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (originalAssetId != null) 'original_asset_id': originalAssetId,
      if (displayName != null) 'display_name': displayName,
      if (mimeType != null) 'mime_type': mimeType,
      if (isVideo != null) 'is_video': isVideo,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (storagePath != null) 'storage_path': storagePath,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (durationMs != null) 'duration_ms': durationMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TrashEntryCompanion copyWith({
    Value<String>? id,
    Value<String?>? originalAssetId,
    Value<String>? displayName,
    Value<String>? mimeType,
    Value<bool>? isVideo,
    Value<int>? sizeBytes,
    Value<int>? deletedAt,
    Value<String>? storagePath,
    Value<int?>? width,
    Value<int?>? height,
    Value<int?>? durationMs,
    Value<int>? rowid,
  }) {
    return TrashEntryCompanion(
      id: id ?? this.id,
      originalAssetId: originalAssetId ?? this.originalAssetId,
      displayName: displayName ?? this.displayName,
      mimeType: mimeType ?? this.mimeType,
      isVideo: isVideo ?? this.isVideo,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      deletedAt: deletedAt ?? this.deletedAt,
      storagePath: storagePath ?? this.storagePath,
      width: width ?? this.width,
      height: height ?? this.height,
      durationMs: durationMs ?? this.durationMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (originalAssetId.present) {
      map['original_asset_id'] = Variable<String>(originalAssetId.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (isVideo.present) {
      map['is_video'] = Variable<bool>(isVideo.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (storagePath.present) {
      map['storage_path'] = Variable<String>(storagePath.value);
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrashEntryCompanion(')
          ..write('id: $id, ')
          ..write('originalAssetId: $originalAssetId, ')
          ..write('displayName: $displayName, ')
          ..write('mimeType: $mimeType, ')
          ..write('isVideo: $isVideo, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('storagePath: $storagePath, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('durationMs: $durationMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VaultEntryTable extends VaultEntry
    with TableInfo<$VaultEntryTable, VaultEntryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VaultEntryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isVideoMeta = const VerificationMeta(
    'isVideo',
  );
  @override
  late final GeneratedColumn<bool> isVideo = GeneratedColumn<bool>(
    'is_video',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_video" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _encryptedPathMeta = const VerificationMeta(
    'encryptedPath',
  );
  @override
  late final GeneratedColumn<String> encryptedPath = GeneratedColumn<String>(
    'encrypted_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _thumbPathMeta = const VerificationMeta(
    'thumbPath',
  );
  @override
  late final GeneratedColumn<String> thumbPath = GeneratedColumn<String>(
    'thumb_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _originalHashMeta = const VerificationMeta(
    'originalHash',
  );
  @override
  late final GeneratedColumn<String> originalHash = GeneratedColumn<String>(
    'original_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    displayName,
    mimeType,
    isVideo,
    sizeBytes,
    createdAt,
    encryptedPath,
    thumbPath,
    width,
    height,
    durationMs,
    originalHash,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vault_entry';
  @override
  VerificationContext validateIntegrity(
    Insertable<VaultEntryData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_mimeTypeMeta);
    }
    if (data.containsKey('is_video')) {
      context.handle(
        _isVideoMeta,
        isVideo.isAcceptableOrUnknown(data['is_video']!, _isVideoMeta),
      );
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('encrypted_path')) {
      context.handle(
        _encryptedPathMeta,
        encryptedPath.isAcceptableOrUnknown(
          data['encrypted_path']!,
          _encryptedPathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_encryptedPathMeta);
    }
    if (data.containsKey('thumb_path')) {
      context.handle(
        _thumbPathMeta,
        thumbPath.isAcceptableOrUnknown(data['thumb_path']!, _thumbPathMeta),
      );
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('original_hash')) {
      context.handle(
        _originalHashMeta,
        originalHash.isAcceptableOrUnknown(
          data['original_hash']!,
          _originalHashMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VaultEntryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VaultEntryData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      )!,
      isVideo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_video'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      encryptedPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}encrypted_path'],
      )!,
      thumbPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thumb_path'],
      ),
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}width'],
      ),
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      ),
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      ),
      originalHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}original_hash'],
      ),
    );
  }

  @override
  $VaultEntryTable createAlias(String alias) {
    return $VaultEntryTable(attachedDatabase, alias);
  }
}

class VaultEntryData extends DataClass implements Insertable<VaultEntryData> {
  final String id;
  final String displayName;
  final String mimeType;
  final bool isVideo;
  final int sizeBytes;
  final int createdAt;
  final String encryptedPath;
  final String? thumbPath;
  final int? width;
  final int? height;
  final int? durationMs;
  final String? originalHash;
  const VaultEntryData({
    required this.id,
    required this.displayName,
    required this.mimeType,
    required this.isVideo,
    required this.sizeBytes,
    required this.createdAt,
    required this.encryptedPath,
    this.thumbPath,
    this.width,
    this.height,
    this.durationMs,
    this.originalHash,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['display_name'] = Variable<String>(displayName);
    map['mime_type'] = Variable<String>(mimeType);
    map['is_video'] = Variable<bool>(isVideo);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['created_at'] = Variable<int>(createdAt);
    map['encrypted_path'] = Variable<String>(encryptedPath);
    if (!nullToAbsent || thumbPath != null) {
      map['thumb_path'] = Variable<String>(thumbPath);
    }
    if (!nullToAbsent || width != null) {
      map['width'] = Variable<int>(width);
    }
    if (!nullToAbsent || height != null) {
      map['height'] = Variable<int>(height);
    }
    if (!nullToAbsent || durationMs != null) {
      map['duration_ms'] = Variable<int>(durationMs);
    }
    if (!nullToAbsent || originalHash != null) {
      map['original_hash'] = Variable<String>(originalHash);
    }
    return map;
  }

  VaultEntryCompanion toCompanion(bool nullToAbsent) {
    return VaultEntryCompanion(
      id: Value(id),
      displayName: Value(displayName),
      mimeType: Value(mimeType),
      isVideo: Value(isVideo),
      sizeBytes: Value(sizeBytes),
      createdAt: Value(createdAt),
      encryptedPath: Value(encryptedPath),
      thumbPath: thumbPath == null && nullToAbsent
          ? const Value.absent()
          : Value(thumbPath),
      width: width == null && nullToAbsent
          ? const Value.absent()
          : Value(width),
      height: height == null && nullToAbsent
          ? const Value.absent()
          : Value(height),
      durationMs: durationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMs),
      originalHash: originalHash == null && nullToAbsent
          ? const Value.absent()
          : Value(originalHash),
    );
  }

  factory VaultEntryData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VaultEntryData(
      id: serializer.fromJson<String>(json['id']),
      displayName: serializer.fromJson<String>(json['displayName']),
      mimeType: serializer.fromJson<String>(json['mimeType']),
      isVideo: serializer.fromJson<bool>(json['isVideo']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      encryptedPath: serializer.fromJson<String>(json['encryptedPath']),
      thumbPath: serializer.fromJson<String?>(json['thumbPath']),
      width: serializer.fromJson<int?>(json['width']),
      height: serializer.fromJson<int?>(json['height']),
      durationMs: serializer.fromJson<int?>(json['durationMs']),
      originalHash: serializer.fromJson<String?>(json['originalHash']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'displayName': serializer.toJson<String>(displayName),
      'mimeType': serializer.toJson<String>(mimeType),
      'isVideo': serializer.toJson<bool>(isVideo),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'createdAt': serializer.toJson<int>(createdAt),
      'encryptedPath': serializer.toJson<String>(encryptedPath),
      'thumbPath': serializer.toJson<String?>(thumbPath),
      'width': serializer.toJson<int?>(width),
      'height': serializer.toJson<int?>(height),
      'durationMs': serializer.toJson<int?>(durationMs),
      'originalHash': serializer.toJson<String?>(originalHash),
    };
  }

  VaultEntryData copyWith({
    String? id,
    String? displayName,
    String? mimeType,
    bool? isVideo,
    int? sizeBytes,
    int? createdAt,
    String? encryptedPath,
    Value<String?> thumbPath = const Value.absent(),
    Value<int?> width = const Value.absent(),
    Value<int?> height = const Value.absent(),
    Value<int?> durationMs = const Value.absent(),
    Value<String?> originalHash = const Value.absent(),
  }) => VaultEntryData(
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
    mimeType: mimeType ?? this.mimeType,
    isVideo: isVideo ?? this.isVideo,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    createdAt: createdAt ?? this.createdAt,
    encryptedPath: encryptedPath ?? this.encryptedPath,
    thumbPath: thumbPath.present ? thumbPath.value : this.thumbPath,
    width: width.present ? width.value : this.width,
    height: height.present ? height.value : this.height,
    durationMs: durationMs.present ? durationMs.value : this.durationMs,
    originalHash: originalHash.present ? originalHash.value : this.originalHash,
  );
  VaultEntryData copyWithCompanion(VaultEntryCompanion data) {
    return VaultEntryData(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      isVideo: data.isVideo.present ? data.isVideo.value : this.isVideo,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      encryptedPath: data.encryptedPath.present
          ? data.encryptedPath.value
          : this.encryptedPath,
      thumbPath: data.thumbPath.present ? data.thumbPath.value : this.thumbPath,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      originalHash: data.originalHash.present
          ? data.originalHash.value
          : this.originalHash,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VaultEntryData(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('mimeType: $mimeType, ')
          ..write('isVideo: $isVideo, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('createdAt: $createdAt, ')
          ..write('encryptedPath: $encryptedPath, ')
          ..write('thumbPath: $thumbPath, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('durationMs: $durationMs, ')
          ..write('originalHash: $originalHash')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    displayName,
    mimeType,
    isVideo,
    sizeBytes,
    createdAt,
    encryptedPath,
    thumbPath,
    width,
    height,
    durationMs,
    originalHash,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VaultEntryData &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.mimeType == this.mimeType &&
          other.isVideo == this.isVideo &&
          other.sizeBytes == this.sizeBytes &&
          other.createdAt == this.createdAt &&
          other.encryptedPath == this.encryptedPath &&
          other.thumbPath == this.thumbPath &&
          other.width == this.width &&
          other.height == this.height &&
          other.durationMs == this.durationMs &&
          other.originalHash == this.originalHash);
}

class VaultEntryCompanion extends UpdateCompanion<VaultEntryData> {
  final Value<String> id;
  final Value<String> displayName;
  final Value<String> mimeType;
  final Value<bool> isVideo;
  final Value<int> sizeBytes;
  final Value<int> createdAt;
  final Value<String> encryptedPath;
  final Value<String?> thumbPath;
  final Value<int?> width;
  final Value<int?> height;
  final Value<int?> durationMs;
  final Value<String?> originalHash;
  final Value<int> rowid;
  const VaultEntryCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.isVideo = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.encryptedPath = const Value.absent(),
    this.thumbPath = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.originalHash = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VaultEntryCompanion.insert({
    required String id,
    required String displayName,
    required String mimeType,
    this.isVideo = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    required int createdAt,
    required String encryptedPath,
    this.thumbPath = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.originalHash = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       displayName = Value(displayName),
       mimeType = Value(mimeType),
       createdAt = Value(createdAt),
       encryptedPath = Value(encryptedPath);
  static Insertable<VaultEntryData> custom({
    Expression<String>? id,
    Expression<String>? displayName,
    Expression<String>? mimeType,
    Expression<bool>? isVideo,
    Expression<int>? sizeBytes,
    Expression<int>? createdAt,
    Expression<String>? encryptedPath,
    Expression<String>? thumbPath,
    Expression<int>? width,
    Expression<int>? height,
    Expression<int>? durationMs,
    Expression<String>? originalHash,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (mimeType != null) 'mime_type': mimeType,
      if (isVideo != null) 'is_video': isVideo,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (createdAt != null) 'created_at': createdAt,
      if (encryptedPath != null) 'encrypted_path': encryptedPath,
      if (thumbPath != null) 'thumb_path': thumbPath,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (durationMs != null) 'duration_ms': durationMs,
      if (originalHash != null) 'original_hash': originalHash,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VaultEntryCompanion copyWith({
    Value<String>? id,
    Value<String>? displayName,
    Value<String>? mimeType,
    Value<bool>? isVideo,
    Value<int>? sizeBytes,
    Value<int>? createdAt,
    Value<String>? encryptedPath,
    Value<String?>? thumbPath,
    Value<int?>? width,
    Value<int?>? height,
    Value<int?>? durationMs,
    Value<String?>? originalHash,
    Value<int>? rowid,
  }) {
    return VaultEntryCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      mimeType: mimeType ?? this.mimeType,
      isVideo: isVideo ?? this.isVideo,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      createdAt: createdAt ?? this.createdAt,
      encryptedPath: encryptedPath ?? this.encryptedPath,
      thumbPath: thumbPath ?? this.thumbPath,
      width: width ?? this.width,
      height: height ?? this.height,
      durationMs: durationMs ?? this.durationMs,
      originalHash: originalHash ?? this.originalHash,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (isVideo.present) {
      map['is_video'] = Variable<bool>(isVideo.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (encryptedPath.present) {
      map['encrypted_path'] = Variable<String>(encryptedPath.value);
    }
    if (thumbPath.present) {
      map['thumb_path'] = Variable<String>(thumbPath.value);
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (originalHash.present) {
      map['original_hash'] = Variable<String>(originalHash.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VaultEntryCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('mimeType: $mimeType, ')
          ..write('isVideo: $isVideo, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('createdAt: $createdAt, ')
          ..write('encryptedPath: $encryptedPath, ')
          ..write('thumbPath: $thumbPath, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('durationMs: $durationMs, ')
          ..write('originalHash: $originalHash, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CollectionsTable extends Collections
    with TableInfo<$CollectionsTable, Collection> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CollectionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _coverAssetIdMeta = const VerificationMeta(
    'coverAssetId',
  );
  @override
  late final GeneratedColumn<String> coverAssetId = GeneratedColumn<String>(
    'cover_asset_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortIndexMeta = const VerificationMeta(
    'sortIndex',
  );
  @override
  late final GeneratedColumn<int> sortIndex = GeneratedColumn<int>(
    'sort_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    createdAt,
    coverAssetId,
    sortIndex,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'collections';
  @override
  VerificationContext validateIntegrity(
    Insertable<Collection> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('cover_asset_id')) {
      context.handle(
        _coverAssetIdMeta,
        coverAssetId.isAcceptableOrUnknown(
          data['cover_asset_id']!,
          _coverAssetIdMeta,
        ),
      );
    }
    if (data.containsKey('sort_index')) {
      context.handle(
        _sortIndexMeta,
        sortIndex.isAcceptableOrUnknown(data['sort_index']!, _sortIndexMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Collection map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Collection(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      coverAssetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_asset_id'],
      ),
      sortIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_index'],
      )!,
    );
  }

  @override
  $CollectionsTable createAlias(String alias) {
    return $CollectionsTable(attachedDatabase, alias);
  }
}

class Collection extends DataClass implements Insertable<Collection> {
  final String id;
  final String name;
  final int createdAt;
  final String? coverAssetId;
  final int sortIndex;
  const Collection({
    required this.id,
    required this.name,
    required this.createdAt,
    this.coverAssetId,
    required this.sortIndex,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<int>(createdAt);
    if (!nullToAbsent || coverAssetId != null) {
      map['cover_asset_id'] = Variable<String>(coverAssetId);
    }
    map['sort_index'] = Variable<int>(sortIndex);
    return map;
  }

  CollectionsCompanion toCompanion(bool nullToAbsent) {
    return CollectionsCompanion(
      id: Value(id),
      name: Value(name),
      createdAt: Value(createdAt),
      coverAssetId: coverAssetId == null && nullToAbsent
          ? const Value.absent()
          : Value(coverAssetId),
      sortIndex: Value(sortIndex),
    );
  }

  factory Collection.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Collection(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      coverAssetId: serializer.fromJson<String?>(json['coverAssetId']),
      sortIndex: serializer.fromJson<int>(json['sortIndex']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'createdAt': serializer.toJson<int>(createdAt),
      'coverAssetId': serializer.toJson<String?>(coverAssetId),
      'sortIndex': serializer.toJson<int>(sortIndex),
    };
  }

  Collection copyWith({
    String? id,
    String? name,
    int? createdAt,
    Value<String?> coverAssetId = const Value.absent(),
    int? sortIndex,
  }) => Collection(
    id: id ?? this.id,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
    coverAssetId: coverAssetId.present ? coverAssetId.value : this.coverAssetId,
    sortIndex: sortIndex ?? this.sortIndex,
  );
  Collection copyWithCompanion(CollectionsCompanion data) {
    return Collection(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      coverAssetId: data.coverAssetId.present
          ? data.coverAssetId.value
          : this.coverAssetId,
      sortIndex: data.sortIndex.present ? data.sortIndex.value : this.sortIndex,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Collection(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('coverAssetId: $coverAssetId, ')
          ..write('sortIndex: $sortIndex')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, createdAt, coverAssetId, sortIndex);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Collection &&
          other.id == this.id &&
          other.name == this.name &&
          other.createdAt == this.createdAt &&
          other.coverAssetId == this.coverAssetId &&
          other.sortIndex == this.sortIndex);
}

class CollectionsCompanion extends UpdateCompanion<Collection> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> createdAt;
  final Value<String?> coverAssetId;
  final Value<int> sortIndex;
  final Value<int> rowid;
  const CollectionsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.coverAssetId = const Value.absent(),
    this.sortIndex = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CollectionsCompanion.insert({
    required String id,
    required String name,
    required int createdAt,
    this.coverAssetId = const Value.absent(),
    this.sortIndex = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<Collection> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? createdAt,
    Expression<String>? coverAssetId,
    Expression<int>? sortIndex,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
      if (coverAssetId != null) 'cover_asset_id': coverAssetId,
      if (sortIndex != null) 'sort_index': sortIndex,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CollectionsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<int>? createdAt,
    Value<String?>? coverAssetId,
    Value<int>? sortIndex,
    Value<int>? rowid,
  }) {
    return CollectionsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      coverAssetId: coverAssetId ?? this.coverAssetId,
      sortIndex: sortIndex ?? this.sortIndex,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (coverAssetId.present) {
      map['cover_asset_id'] = Variable<String>(coverAssetId.value);
    }
    if (sortIndex.present) {
      map['sort_index'] = Variable<int>(sortIndex.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CollectionsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('coverAssetId: $coverAssetId, ')
          ..write('sortIndex: $sortIndex, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CollectionItemsTable extends CollectionItems
    with TableInfo<$CollectionItemsTable, CollectionItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CollectionItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _collectionIdMeta = const VerificationMeta(
    'collectionId',
  );
  @override
  late final GeneratedColumn<String> collectionId = GeneratedColumn<String>(
    'collection_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _assetIdMeta = const VerificationMeta(
    'assetId',
  );
  @override
  late final GeneratedColumn<String> assetId = GeneratedColumn<String>(
    'asset_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<int> addedAt = GeneratedColumn<int>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [collectionId, assetId, addedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'collection_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<CollectionItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('collection_id')) {
      context.handle(
        _collectionIdMeta,
        collectionId.isAcceptableOrUnknown(
          data['collection_id']!,
          _collectionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_collectionIdMeta);
    }
    if (data.containsKey('asset_id')) {
      context.handle(
        _assetIdMeta,
        assetId.isAcceptableOrUnknown(data['asset_id']!, _assetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_assetIdMeta);
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {collectionId, assetId};
  @override
  CollectionItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CollectionItem(
      collectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collection_id'],
      )!,
      assetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}asset_id'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}added_at'],
      )!,
    );
  }

  @override
  $CollectionItemsTable createAlias(String alias) {
    return $CollectionItemsTable(attachedDatabase, alias);
  }
}

class CollectionItem extends DataClass implements Insertable<CollectionItem> {
  final String collectionId;
  final String assetId;
  final int addedAt;
  const CollectionItem({
    required this.collectionId,
    required this.assetId,
    required this.addedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['collection_id'] = Variable<String>(collectionId);
    map['asset_id'] = Variable<String>(assetId);
    map['added_at'] = Variable<int>(addedAt);
    return map;
  }

  CollectionItemsCompanion toCompanion(bool nullToAbsent) {
    return CollectionItemsCompanion(
      collectionId: Value(collectionId),
      assetId: Value(assetId),
      addedAt: Value(addedAt),
    );
  }

  factory CollectionItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CollectionItem(
      collectionId: serializer.fromJson<String>(json['collectionId']),
      assetId: serializer.fromJson<String>(json['assetId']),
      addedAt: serializer.fromJson<int>(json['addedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'collectionId': serializer.toJson<String>(collectionId),
      'assetId': serializer.toJson<String>(assetId),
      'addedAt': serializer.toJson<int>(addedAt),
    };
  }

  CollectionItem copyWith({
    String? collectionId,
    String? assetId,
    int? addedAt,
  }) => CollectionItem(
    collectionId: collectionId ?? this.collectionId,
    assetId: assetId ?? this.assetId,
    addedAt: addedAt ?? this.addedAt,
  );
  CollectionItem copyWithCompanion(CollectionItemsCompanion data) {
    return CollectionItem(
      collectionId: data.collectionId.present
          ? data.collectionId.value
          : this.collectionId,
      assetId: data.assetId.present ? data.assetId.value : this.assetId,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CollectionItem(')
          ..write('collectionId: $collectionId, ')
          ..write('assetId: $assetId, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(collectionId, assetId, addedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CollectionItem &&
          other.collectionId == this.collectionId &&
          other.assetId == this.assetId &&
          other.addedAt == this.addedAt);
}

class CollectionItemsCompanion extends UpdateCompanion<CollectionItem> {
  final Value<String> collectionId;
  final Value<String> assetId;
  final Value<int> addedAt;
  final Value<int> rowid;
  const CollectionItemsCompanion({
    this.collectionId = const Value.absent(),
    this.assetId = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CollectionItemsCompanion.insert({
    required String collectionId,
    required String assetId,
    required int addedAt,
    this.rowid = const Value.absent(),
  }) : collectionId = Value(collectionId),
       assetId = Value(assetId),
       addedAt = Value(addedAt);
  static Insertable<CollectionItem> custom({
    Expression<String>? collectionId,
    Expression<String>? assetId,
    Expression<int>? addedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (collectionId != null) 'collection_id': collectionId,
      if (assetId != null) 'asset_id': assetId,
      if (addedAt != null) 'added_at': addedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CollectionItemsCompanion copyWith({
    Value<String>? collectionId,
    Value<String>? assetId,
    Value<int>? addedAt,
    Value<int>? rowid,
  }) {
    return CollectionItemsCompanion(
      collectionId: collectionId ?? this.collectionId,
      assetId: assetId ?? this.assetId,
      addedAt: addedAt ?? this.addedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (collectionId.present) {
      map['collection_id'] = Variable<String>(collectionId.value);
    }
    if (assetId.present) {
      map['asset_id'] = Variable<String>(assetId.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<int>(addedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CollectionItemsCompanion(')
          ..write('collectionId: $collectionId, ')
          ..write('assetId: $assetId, ')
          ..write('addedAt: $addedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $MediaMetaTable mediaMeta = $MediaMetaTable(this);
  late final $AlbumMetaTable albumMeta = $AlbumMetaTable(this);
  late final $TrashEntryTable trashEntry = $TrashEntryTable(this);
  late final $VaultEntryTable vaultEntry = $VaultEntryTable(this);
  late final $CollectionsTable collections = $CollectionsTable(this);
  late final $CollectionItemsTable collectionItems = $CollectionItemsTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    mediaMeta,
    albumMeta,
    trashEntry,
    vaultEntry,
    collections,
    collectionItems,
  ];
}

typedef $$MediaMetaTableCreateCompanionBuilder =
    MediaMetaCompanion Function({
      required String assetId,
      Value<bool> isFavorite,
      Value<String> tags,
      Value<String?> pHash,
      Value<String?> contentHash,
      Value<double?> blurScore,
      Value<int?> dominantColor,
      Value<int?> width,
      Value<int?> height,
      Value<int?> sizeBytes,
      Value<String?> title,
      Value<String?> mimeType,
      Value<int?> dateAdded,
      Value<int?> durationMs,
      Value<int> scanVersion,
      Value<int> rowid,
    });
typedef $$MediaMetaTableUpdateCompanionBuilder =
    MediaMetaCompanion Function({
      Value<String> assetId,
      Value<bool> isFavorite,
      Value<String> tags,
      Value<String?> pHash,
      Value<String?> contentHash,
      Value<double?> blurScore,
      Value<int?> dominantColor,
      Value<int?> width,
      Value<int?> height,
      Value<int?> sizeBytes,
      Value<String?> title,
      Value<String?> mimeType,
      Value<int?> dateAdded,
      Value<int?> durationMs,
      Value<int> scanVersion,
      Value<int> rowid,
    });

class $$MediaMetaTableFilterComposer
    extends Composer<_$AppDatabase, $MediaMetaTable> {
  $$MediaMetaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get assetId => $composableBuilder(
    column: $table.assetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pHash => $composableBuilder(
    column: $table.pHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get blurScore => $composableBuilder(
    column: $table.blurScore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dominantColor => $composableBuilder(
    column: $table.dominantColor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dateAdded => $composableBuilder(
    column: $table.dateAdded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scanVersion => $composableBuilder(
    column: $table.scanVersion,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MediaMetaTableOrderingComposer
    extends Composer<_$AppDatabase, $MediaMetaTable> {
  $$MediaMetaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get assetId => $composableBuilder(
    column: $table.assetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pHash => $composableBuilder(
    column: $table.pHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get blurScore => $composableBuilder(
    column: $table.blurScore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dominantColor => $composableBuilder(
    column: $table.dominantColor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dateAdded => $composableBuilder(
    column: $table.dateAdded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scanVersion => $composableBuilder(
    column: $table.scanVersion,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MediaMetaTableAnnotationComposer
    extends Composer<_$AppDatabase, $MediaMetaTable> {
  $$MediaMetaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get assetId =>
      $composableBuilder(column: $table.assetId, builder: (column) => column);

  GeneratedColumn<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tags =>
      $composableBuilder(column: $table.tags, builder: (column) => column);

  GeneratedColumn<String> get pHash =>
      $composableBuilder(column: $table.pHash, builder: (column) => column);

  GeneratedColumn<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => column,
  );

  GeneratedColumn<double> get blurScore =>
      $composableBuilder(column: $table.blurScore, builder: (column) => column);

  GeneratedColumn<int> get dominantColor => $composableBuilder(
    column: $table.dominantColor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<int> get dateAdded =>
      $composableBuilder(column: $table.dateAdded, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get scanVersion => $composableBuilder(
    column: $table.scanVersion,
    builder: (column) => column,
  );
}

class $$MediaMetaTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MediaMetaTable,
          MediaMetaData,
          $$MediaMetaTableFilterComposer,
          $$MediaMetaTableOrderingComposer,
          $$MediaMetaTableAnnotationComposer,
          $$MediaMetaTableCreateCompanionBuilder,
          $$MediaMetaTableUpdateCompanionBuilder,
          (
            MediaMetaData,
            BaseReferences<_$AppDatabase, $MediaMetaTable, MediaMetaData>,
          ),
          MediaMetaData,
          PrefetchHooks Function()
        > {
  $$MediaMetaTableTableManager(_$AppDatabase db, $MediaMetaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MediaMetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MediaMetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MediaMetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> assetId = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
                Value<String> tags = const Value.absent(),
                Value<String?> pHash = const Value.absent(),
                Value<String?> contentHash = const Value.absent(),
                Value<double?> blurScore = const Value.absent(),
                Value<int?> dominantColor = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<int?> sizeBytes = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> mimeType = const Value.absent(),
                Value<int?> dateAdded = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<int> scanVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MediaMetaCompanion(
                assetId: assetId,
                isFavorite: isFavorite,
                tags: tags,
                pHash: pHash,
                contentHash: contentHash,
                blurScore: blurScore,
                dominantColor: dominantColor,
                width: width,
                height: height,
                sizeBytes: sizeBytes,
                title: title,
                mimeType: mimeType,
                dateAdded: dateAdded,
                durationMs: durationMs,
                scanVersion: scanVersion,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String assetId,
                Value<bool> isFavorite = const Value.absent(),
                Value<String> tags = const Value.absent(),
                Value<String?> pHash = const Value.absent(),
                Value<String?> contentHash = const Value.absent(),
                Value<double?> blurScore = const Value.absent(),
                Value<int?> dominantColor = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<int?> sizeBytes = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> mimeType = const Value.absent(),
                Value<int?> dateAdded = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<int> scanVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MediaMetaCompanion.insert(
                assetId: assetId,
                isFavorite: isFavorite,
                tags: tags,
                pHash: pHash,
                contentHash: contentHash,
                blurScore: blurScore,
                dominantColor: dominantColor,
                width: width,
                height: height,
                sizeBytes: sizeBytes,
                title: title,
                mimeType: mimeType,
                dateAdded: dateAdded,
                durationMs: durationMs,
                scanVersion: scanVersion,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MediaMetaTable, MediaMetaData>(table),
                  BaseReferences<_$AppDatabase, $MediaMetaTable, MediaMetaData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MediaMetaTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MediaMetaTable,
      MediaMetaData,
      $$MediaMetaTableFilterComposer,
      $$MediaMetaTableOrderingComposer,
      $$MediaMetaTableAnnotationComposer,
      $$MediaMetaTableCreateCompanionBuilder,
      $$MediaMetaTableUpdateCompanionBuilder,
      (
        MediaMetaData,
        BaseReferences<_$AppDatabase, $MediaMetaTable, MediaMetaData>,
      ),
      MediaMetaData,
      PrefetchHooks Function()
    >;
typedef $$AlbumMetaTableCreateCompanionBuilder =
    AlbumMetaCompanion Function({
      required String albumId,
      Value<String> name,
      Value<bool> pinned,
      Value<bool> hidden,
      Value<int> sortIndex,
      Value<String?> coverAssetId,
      Value<int> rowid,
    });
typedef $$AlbumMetaTableUpdateCompanionBuilder =
    AlbumMetaCompanion Function({
      Value<String> albumId,
      Value<String> name,
      Value<bool> pinned,
      Value<bool> hidden,
      Value<int> sortIndex,
      Value<String?> coverAssetId,
      Value<int> rowid,
    });

class $$AlbumMetaTableFilterComposer
    extends Composer<_$AppDatabase, $AlbumMetaTable> {
  $$AlbumMetaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get albumId => $composableBuilder(
    column: $table.albumId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get pinned => $composableBuilder(
    column: $table.pinned,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortIndex => $composableBuilder(
    column: $table.sortIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverAssetId => $composableBuilder(
    column: $table.coverAssetId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AlbumMetaTableOrderingComposer
    extends Composer<_$AppDatabase, $AlbumMetaTable> {
  $$AlbumMetaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get albumId => $composableBuilder(
    column: $table.albumId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get pinned => $composableBuilder(
    column: $table.pinned,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortIndex => $composableBuilder(
    column: $table.sortIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverAssetId => $composableBuilder(
    column: $table.coverAssetId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AlbumMetaTableAnnotationComposer
    extends Composer<_$AppDatabase, $AlbumMetaTable> {
  $$AlbumMetaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get albumId =>
      $composableBuilder(column: $table.albumId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<bool> get pinned =>
      $composableBuilder(column: $table.pinned, builder: (column) => column);

  GeneratedColumn<bool> get hidden =>
      $composableBuilder(column: $table.hidden, builder: (column) => column);

  GeneratedColumn<int> get sortIndex =>
      $composableBuilder(column: $table.sortIndex, builder: (column) => column);

  GeneratedColumn<String> get coverAssetId => $composableBuilder(
    column: $table.coverAssetId,
    builder: (column) => column,
  );
}

class $$AlbumMetaTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AlbumMetaTable,
          AlbumMetaData,
          $$AlbumMetaTableFilterComposer,
          $$AlbumMetaTableOrderingComposer,
          $$AlbumMetaTableAnnotationComposer,
          $$AlbumMetaTableCreateCompanionBuilder,
          $$AlbumMetaTableUpdateCompanionBuilder,
          (
            AlbumMetaData,
            BaseReferences<_$AppDatabase, $AlbumMetaTable, AlbumMetaData>,
          ),
          AlbumMetaData,
          PrefetchHooks Function()
        > {
  $$AlbumMetaTableTableManager(_$AppDatabase db, $AlbumMetaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AlbumMetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AlbumMetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AlbumMetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> albumId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<bool> pinned = const Value.absent(),
                Value<bool> hidden = const Value.absent(),
                Value<int> sortIndex = const Value.absent(),
                Value<String?> coverAssetId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AlbumMetaCompanion(
                albumId: albumId,
                name: name,
                pinned: pinned,
                hidden: hidden,
                sortIndex: sortIndex,
                coverAssetId: coverAssetId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String albumId,
                Value<String> name = const Value.absent(),
                Value<bool> pinned = const Value.absent(),
                Value<bool> hidden = const Value.absent(),
                Value<int> sortIndex = const Value.absent(),
                Value<String?> coverAssetId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AlbumMetaCompanion.insert(
                albumId: albumId,
                name: name,
                pinned: pinned,
                hidden: hidden,
                sortIndex: sortIndex,
                coverAssetId: coverAssetId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AlbumMetaTable, AlbumMetaData>(table),
                  BaseReferences<_$AppDatabase, $AlbumMetaTable, AlbumMetaData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AlbumMetaTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AlbumMetaTable,
      AlbumMetaData,
      $$AlbumMetaTableFilterComposer,
      $$AlbumMetaTableOrderingComposer,
      $$AlbumMetaTableAnnotationComposer,
      $$AlbumMetaTableCreateCompanionBuilder,
      $$AlbumMetaTableUpdateCompanionBuilder,
      (
        AlbumMetaData,
        BaseReferences<_$AppDatabase, $AlbumMetaTable, AlbumMetaData>,
      ),
      AlbumMetaData,
      PrefetchHooks Function()
    >;
typedef $$TrashEntryTableCreateCompanionBuilder =
    TrashEntryCompanion Function({
      required String id,
      Value<String?> originalAssetId,
      required String displayName,
      required String mimeType,
      Value<bool> isVideo,
      Value<int> sizeBytes,
      required int deletedAt,
      required String storagePath,
      Value<int?> width,
      Value<int?> height,
      Value<int?> durationMs,
      Value<int> rowid,
    });
typedef $$TrashEntryTableUpdateCompanionBuilder =
    TrashEntryCompanion Function({
      Value<String> id,
      Value<String?> originalAssetId,
      Value<String> displayName,
      Value<String> mimeType,
      Value<bool> isVideo,
      Value<int> sizeBytes,
      Value<int> deletedAt,
      Value<String> storagePath,
      Value<int?> width,
      Value<int?> height,
      Value<int?> durationMs,
      Value<int> rowid,
    });

class $$TrashEntryTableFilterComposer
    extends Composer<_$AppDatabase, $TrashEntryTable> {
  $$TrashEntryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get originalAssetId => $composableBuilder(
    column: $table.originalAssetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isVideo => $composableBuilder(
    column: $table.isVideo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get storagePath => $composableBuilder(
    column: $table.storagePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TrashEntryTableOrderingComposer
    extends Composer<_$AppDatabase, $TrashEntryTable> {
  $$TrashEntryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originalAssetId => $composableBuilder(
    column: $table.originalAssetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isVideo => $composableBuilder(
    column: $table.isVideo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get storagePath => $composableBuilder(
    column: $table.storagePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TrashEntryTableAnnotationComposer
    extends Composer<_$AppDatabase, $TrashEntryTable> {
  $$TrashEntryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get originalAssetId => $composableBuilder(
    column: $table.originalAssetId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<bool> get isVideo =>
      $composableBuilder(column: $table.isVideo, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get storagePath => $composableBuilder(
    column: $table.storagePath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );
}

class $$TrashEntryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TrashEntryTable,
          TrashEntryData,
          $$TrashEntryTableFilterComposer,
          $$TrashEntryTableOrderingComposer,
          $$TrashEntryTableAnnotationComposer,
          $$TrashEntryTableCreateCompanionBuilder,
          $$TrashEntryTableUpdateCompanionBuilder,
          (
            TrashEntryData,
            BaseReferences<_$AppDatabase, $TrashEntryTable, TrashEntryData>,
          ),
          TrashEntryData,
          PrefetchHooks Function()
        > {
  $$TrashEntryTableTableManager(_$AppDatabase db, $TrashEntryTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TrashEntryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TrashEntryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TrashEntryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> originalAssetId = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> mimeType = const Value.absent(),
                Value<bool> isVideo = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<int> deletedAt = const Value.absent(),
                Value<String> storagePath = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TrashEntryCompanion(
                id: id,
                originalAssetId: originalAssetId,
                displayName: displayName,
                mimeType: mimeType,
                isVideo: isVideo,
                sizeBytes: sizeBytes,
                deletedAt: deletedAt,
                storagePath: storagePath,
                width: width,
                height: height,
                durationMs: durationMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> originalAssetId = const Value.absent(),
                required String displayName,
                required String mimeType,
                Value<bool> isVideo = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                required int deletedAt,
                required String storagePath,
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TrashEntryCompanion.insert(
                id: id,
                originalAssetId: originalAssetId,
                displayName: displayName,
                mimeType: mimeType,
                isVideo: isVideo,
                sizeBytes: sizeBytes,
                deletedAt: deletedAt,
                storagePath: storagePath,
                width: width,
                height: height,
                durationMs: durationMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TrashEntryTable, TrashEntryData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $TrashEntryTable,
                    TrashEntryData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TrashEntryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TrashEntryTable,
      TrashEntryData,
      $$TrashEntryTableFilterComposer,
      $$TrashEntryTableOrderingComposer,
      $$TrashEntryTableAnnotationComposer,
      $$TrashEntryTableCreateCompanionBuilder,
      $$TrashEntryTableUpdateCompanionBuilder,
      (
        TrashEntryData,
        BaseReferences<_$AppDatabase, $TrashEntryTable, TrashEntryData>,
      ),
      TrashEntryData,
      PrefetchHooks Function()
    >;
typedef $$VaultEntryTableCreateCompanionBuilder =
    VaultEntryCompanion Function({
      required String id,
      required String displayName,
      required String mimeType,
      Value<bool> isVideo,
      Value<int> sizeBytes,
      required int createdAt,
      required String encryptedPath,
      Value<String?> thumbPath,
      Value<int?> width,
      Value<int?> height,
      Value<int?> durationMs,
      Value<String?> originalHash,
      Value<int> rowid,
    });
typedef $$VaultEntryTableUpdateCompanionBuilder =
    VaultEntryCompanion Function({
      Value<String> id,
      Value<String> displayName,
      Value<String> mimeType,
      Value<bool> isVideo,
      Value<int> sizeBytes,
      Value<int> createdAt,
      Value<String> encryptedPath,
      Value<String?> thumbPath,
      Value<int?> width,
      Value<int?> height,
      Value<int?> durationMs,
      Value<String?> originalHash,
      Value<int> rowid,
    });

class $$VaultEntryTableFilterComposer
    extends Composer<_$AppDatabase, $VaultEntryTable> {
  $$VaultEntryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isVideo => $composableBuilder(
    column: $table.isVideo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get encryptedPath => $composableBuilder(
    column: $table.encryptedPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get thumbPath => $composableBuilder(
    column: $table.thumbPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get originalHash => $composableBuilder(
    column: $table.originalHash,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VaultEntryTableOrderingComposer
    extends Composer<_$AppDatabase, $VaultEntryTable> {
  $$VaultEntryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isVideo => $composableBuilder(
    column: $table.isVideo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get encryptedPath => $composableBuilder(
    column: $table.encryptedPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get thumbPath => $composableBuilder(
    column: $table.thumbPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originalHash => $composableBuilder(
    column: $table.originalHash,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VaultEntryTableAnnotationComposer
    extends Composer<_$AppDatabase, $VaultEntryTable> {
  $$VaultEntryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<bool> get isVideo =>
      $composableBuilder(column: $table.isVideo, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get encryptedPath => $composableBuilder(
    column: $table.encryptedPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get thumbPath =>
      $composableBuilder(column: $table.thumbPath, builder: (column) => column);

  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get originalHash => $composableBuilder(
    column: $table.originalHash,
    builder: (column) => column,
  );
}

class $$VaultEntryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VaultEntryTable,
          VaultEntryData,
          $$VaultEntryTableFilterComposer,
          $$VaultEntryTableOrderingComposer,
          $$VaultEntryTableAnnotationComposer,
          $$VaultEntryTableCreateCompanionBuilder,
          $$VaultEntryTableUpdateCompanionBuilder,
          (
            VaultEntryData,
            BaseReferences<_$AppDatabase, $VaultEntryTable, VaultEntryData>,
          ),
          VaultEntryData,
          PrefetchHooks Function()
        > {
  $$VaultEntryTableTableManager(_$AppDatabase db, $VaultEntryTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VaultEntryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VaultEntryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VaultEntryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> mimeType = const Value.absent(),
                Value<bool> isVideo = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<String> encryptedPath = const Value.absent(),
                Value<String?> thumbPath = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<String?> originalHash = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VaultEntryCompanion(
                id: id,
                displayName: displayName,
                mimeType: mimeType,
                isVideo: isVideo,
                sizeBytes: sizeBytes,
                createdAt: createdAt,
                encryptedPath: encryptedPath,
                thumbPath: thumbPath,
                width: width,
                height: height,
                durationMs: durationMs,
                originalHash: originalHash,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String displayName,
                required String mimeType,
                Value<bool> isVideo = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                required int createdAt,
                required String encryptedPath,
                Value<String?> thumbPath = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<String?> originalHash = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VaultEntryCompanion.insert(
                id: id,
                displayName: displayName,
                mimeType: mimeType,
                isVideo: isVideo,
                sizeBytes: sizeBytes,
                createdAt: createdAt,
                encryptedPath: encryptedPath,
                thumbPath: thumbPath,
                width: width,
                height: height,
                durationMs: durationMs,
                originalHash: originalHash,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VaultEntryTable, VaultEntryData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $VaultEntryTable,
                    VaultEntryData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VaultEntryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VaultEntryTable,
      VaultEntryData,
      $$VaultEntryTableFilterComposer,
      $$VaultEntryTableOrderingComposer,
      $$VaultEntryTableAnnotationComposer,
      $$VaultEntryTableCreateCompanionBuilder,
      $$VaultEntryTableUpdateCompanionBuilder,
      (
        VaultEntryData,
        BaseReferences<_$AppDatabase, $VaultEntryTable, VaultEntryData>,
      ),
      VaultEntryData,
      PrefetchHooks Function()
    >;
typedef $$CollectionsTableCreateCompanionBuilder =
    CollectionsCompanion Function({
      required String id,
      required String name,
      required int createdAt,
      Value<String?> coverAssetId,
      Value<int> sortIndex,
      Value<int> rowid,
    });
typedef $$CollectionsTableUpdateCompanionBuilder =
    CollectionsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<int> createdAt,
      Value<String?> coverAssetId,
      Value<int> sortIndex,
      Value<int> rowid,
    });

class $$CollectionsTableFilterComposer
    extends Composer<_$AppDatabase, $CollectionsTable> {
  $$CollectionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverAssetId => $composableBuilder(
    column: $table.coverAssetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortIndex => $composableBuilder(
    column: $table.sortIndex,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CollectionsTableOrderingComposer
    extends Composer<_$AppDatabase, $CollectionsTable> {
  $$CollectionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverAssetId => $composableBuilder(
    column: $table.coverAssetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortIndex => $composableBuilder(
    column: $table.sortIndex,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CollectionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CollectionsTable> {
  $$CollectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get coverAssetId => $composableBuilder(
    column: $table.coverAssetId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortIndex =>
      $composableBuilder(column: $table.sortIndex, builder: (column) => column);
}

class $$CollectionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CollectionsTable,
          Collection,
          $$CollectionsTableFilterComposer,
          $$CollectionsTableOrderingComposer,
          $$CollectionsTableAnnotationComposer,
          $$CollectionsTableCreateCompanionBuilder,
          $$CollectionsTableUpdateCompanionBuilder,
          (
            Collection,
            BaseReferences<_$AppDatabase, $CollectionsTable, Collection>,
          ),
          Collection,
          PrefetchHooks Function()
        > {
  $$CollectionsTableTableManager(_$AppDatabase db, $CollectionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CollectionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CollectionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CollectionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<String?> coverAssetId = const Value.absent(),
                Value<int> sortIndex = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CollectionsCompanion(
                id: id,
                name: name,
                createdAt: createdAt,
                coverAssetId: coverAssetId,
                sortIndex: sortIndex,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required int createdAt,
                Value<String?> coverAssetId = const Value.absent(),
                Value<int> sortIndex = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CollectionsCompanion.insert(
                id: id,
                name: name,
                createdAt: createdAt,
                coverAssetId: coverAssetId,
                sortIndex: sortIndex,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CollectionsTable, Collection>(table),
                  BaseReferences<_$AppDatabase, $CollectionsTable, Collection>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CollectionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CollectionsTable,
      Collection,
      $$CollectionsTableFilterComposer,
      $$CollectionsTableOrderingComposer,
      $$CollectionsTableAnnotationComposer,
      $$CollectionsTableCreateCompanionBuilder,
      $$CollectionsTableUpdateCompanionBuilder,
      (
        Collection,
        BaseReferences<_$AppDatabase, $CollectionsTable, Collection>,
      ),
      Collection,
      PrefetchHooks Function()
    >;
typedef $$CollectionItemsTableCreateCompanionBuilder =
    CollectionItemsCompanion Function({
      required String collectionId,
      required String assetId,
      required int addedAt,
      Value<int> rowid,
    });
typedef $$CollectionItemsTableUpdateCompanionBuilder =
    CollectionItemsCompanion Function({
      Value<String> collectionId,
      Value<String> assetId,
      Value<int> addedAt,
      Value<int> rowid,
    });

class $$CollectionItemsTableFilterComposer
    extends Composer<_$AppDatabase, $CollectionItemsTable> {
  $$CollectionItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get assetId => $composableBuilder(
    column: $table.assetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CollectionItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $CollectionItemsTable> {
  $$CollectionItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get assetId => $composableBuilder(
    column: $table.assetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CollectionItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CollectionItemsTable> {
  $$CollectionItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get assetId =>
      $composableBuilder(column: $table.assetId, builder: (column) => column);

  GeneratedColumn<int> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);
}

class $$CollectionItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CollectionItemsTable,
          CollectionItem,
          $$CollectionItemsTableFilterComposer,
          $$CollectionItemsTableOrderingComposer,
          $$CollectionItemsTableAnnotationComposer,
          $$CollectionItemsTableCreateCompanionBuilder,
          $$CollectionItemsTableUpdateCompanionBuilder,
          (
            CollectionItem,
            BaseReferences<
              _$AppDatabase,
              $CollectionItemsTable,
              CollectionItem
            >,
          ),
          CollectionItem,
          PrefetchHooks Function()
        > {
  $$CollectionItemsTableTableManager(
    _$AppDatabase db,
    $CollectionItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CollectionItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CollectionItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CollectionItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> collectionId = const Value.absent(),
                Value<String> assetId = const Value.absent(),
                Value<int> addedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CollectionItemsCompanion(
                collectionId: collectionId,
                assetId: assetId,
                addedAt: addedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String collectionId,
                required String assetId,
                required int addedAt,
                Value<int> rowid = const Value.absent(),
              }) => CollectionItemsCompanion.insert(
                collectionId: collectionId,
                assetId: assetId,
                addedAt: addedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CollectionItemsTable, CollectionItem>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CollectionItemsTable,
                    CollectionItem
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CollectionItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CollectionItemsTable,
      CollectionItem,
      $$CollectionItemsTableFilterComposer,
      $$CollectionItemsTableOrderingComposer,
      $$CollectionItemsTableAnnotationComposer,
      $$CollectionItemsTableCreateCompanionBuilder,
      $$CollectionItemsTableUpdateCompanionBuilder,
      (
        CollectionItem,
        BaseReferences<_$AppDatabase, $CollectionItemsTable, CollectionItem>,
      ),
      CollectionItem,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$MediaMetaTableTableManager get mediaMeta =>
      $$MediaMetaTableTableManager(_db, _db.mediaMeta);
  $$AlbumMetaTableTableManager get albumMeta =>
      $$AlbumMetaTableTableManager(_db, _db.albumMeta);
  $$TrashEntryTableTableManager get trashEntry =>
      $$TrashEntryTableTableManager(_db, _db.trashEntry);
  $$VaultEntryTableTableManager get vaultEntry =>
      $$VaultEntryTableTableManager(_db, _db.vaultEntry);
  $$CollectionsTableTableManager get collections =>
      $$CollectionsTableTableManager(_db, _db.collections);
  $$CollectionItemsTableTableManager get collectionItems =>
      $$CollectionItemsTableTableManager(_db, _db.collectionItems);
}

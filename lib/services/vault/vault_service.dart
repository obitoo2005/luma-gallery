import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/platform/platform_bridge.dart';
import '../../data/db/app_database.dart';
import '../../data/db/luma_dao.dart';
import '../../data/settings/settings_repository.dart';
import '../library/library_providers.dart';
import '../media/media_actions.dart';
import '../media/thumbnail_cache.dart';
import '../rust/rust_engine.dart';

class VaultException implements Exception {
  VaultException(this.message);
  final String message;
  @override
  String toString() => message;
}

@immutable
class VaultImportResult {
  const VaultImportResult({
    required this.imported,
    required this.keptOriginals,
    required this.failures,
  });
  final int imported;

  /// Items copied into the vault whose original could not be removed.
  final int keptOriginals;
  final List<String> failures;
}

/// Owns the encrypted vault lifecycle:
///
/// * A random 256-bit AES key is generated inside Rust.
/// * On Android the key is wrapped by an Android Keystore AES key and the
///   wrapped blob is the only thing persisted. If Keystore is unavailable the
///   key is wrapped with a key derived from the PBKDF2-HMAC-SHA256 PIN hash.
/// * Plaintext media only ever exists in memory (images/thumbnails) or in a
///   short-lived cache file for the video player, which is deleted on lock.
/// * Imports are verified by decrypting the finished vault file and comparing
///   its plaintext hash before the original is removed.
class VaultService extends ChangeNotifier {
  VaultService({
    required SharedPreferences prefs,
    required this.dao,
    required this.engine,
    required this.bridge,
    required this.thumbnails,
    LocalAuthentication? localAuth,
  })  : _prefs = prefs,
        _localAuth = localAuth;

  static const String _kSalt = 'luma.vault.salt';
  static const String _kPinHash = 'luma.vault.pinHash';
  static const String _kIterations = 'luma.vault.iterations';
  static const String _kMode = 'luma.vault.wrapMode';
  static const String _kWrapped = 'luma.vault.wrapped';
  static const String _kCreated = 'luma.vault.createdAt';
  static const int pinIterations = 120000;
  static const int maxFailedAttempts = 5;
  static const Duration attemptCooldown = Duration(seconds: 30);

  final SharedPreferences _prefs;
  final LumaDao dao;
  final RustEngine engine;
  final PlatformBridge bridge;
  final ThumbnailCache thumbnails;
  LocalAuthentication? _localAuth;

  Uint8List? _key;
  DateTime? _lastActivity;
  final LinkedHashMap<String, Uint8List> _thumbCache =
      LinkedHashMap<String, Uint8List>();
  int _failedAttempts = 0;
  DateTime? _lockedUntil;
  bool _busy = false;

  bool get configured => _prefs.getString(_kSalt) != null;
  bool get unlocked => _key != null;
  bool get busy => _busy;
  bool get keystoreWrap => _prefs.getString(_kMode) == 'keystore';
  int get failedAttempts => _failedAttempts;
  DateTime? get lockedUntil => _lockedUntil;
  DateTime? get createdAt {
    final int? ms = _prefs.getInt(_kCreated);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  LocalAuthentication get _auth => _localAuth ??= LocalAuthentication();

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }

  static bool isValidPin(String pin) => RegExp(r'^\d{4,8}$').hasMatch(pin);

  Future<Directory> _baseDir() async {
    final Directory support = await getApplicationSupportDirectory();
    final Directory dir = Directory(p.join(support.path, 'luma', 'vault'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<Directory> _tmpDir() async {
    final Directory support = await getApplicationSupportDirectory();
    final Directory dir = Directory(p.join(support.path, 'luma', 'vault_tmp'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Uint8List _hexToBytes(String hex) {
    final int length = hex.length ~/ 2;
    final Uint8List out = Uint8List(length);
    for (int i = 0; i < length; i++) {
      out[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
    }
    return out;
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    int diff = 0;
    for (int i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  Uint8List _requireKey() {
    final Uint8List? key = _key;
    if (key == null) throw VaultException('Vault is locked.');
    return key;
  }

  void recordActivity() {
    if (_key != null) _lastActivity = DateTime.now();
  }

  /// Locks when the user has been idle for [limitSeconds].
  void lockIfIdle(int limitSeconds) {
    if (_key == null) return;
    final DateTime? last = _lastActivity;
    if (limitSeconds <= 0 ||
        last == null ||
        DateTime.now().difference(last).inSeconds >= limitSeconds) {
      lock();
    }
  }

  // -------------------------------------------------------------------
  // Setup / unlock
  // -------------------------------------------------------------------

  Future<void> setup(String pin) async {
    if (configured) throw VaultException('A vault already exists on this device.');
    if (!isValidPin(pin)) {
      throw VaultException('Use a 4 to 8 digit PIN.');
    }
    _setBusy(true);
    try {
      await engine.ensureInitialized();
      final String salt = await engine.randomSaltHex();
      final String hash =
          await engine.pinHash(pin: pin, saltHex: salt, iterations: pinIterations);
      final Uint8List key = await engine.vaultGenerateKey();
      if (key.length != 32) throw VaultException('Key generation failed.');
      String mode;
      String wrapped;
      String? keystoreBlob;
      try {
        keystoreBlob = await bridge.wrapVaultKey(base64Encode(key));
      } catch (error) {
        debugPrint('Luma: keystore wrap unavailable: $error');
        keystoreBlob = null;
      }
      if (keystoreBlob != null && keystoreBlob.isNotEmpty) {
        mode = 'keystore';
        wrapped = keystoreBlob;
      } else {
        final Uint8List enc =
            await engine.vaultEncryptBytes(key, _hexToBytes(hash));
        mode = 'pin';
        wrapped = base64Encode(enc);
      }
      await _prefs.setString(_kSalt, salt);
      await _prefs.setString(_kPinHash, hash);
      await _prefs.setInt(_kIterations, pinIterations);
      await _prefs.setString(_kMode, mode);
      await _prefs.setString(_kWrapped, wrapped);
      await _prefs.setInt(_kCreated, DateTime.now().millisecondsSinceEpoch);
      _key = key;
      _lastActivity = DateTime.now();
      _failedAttempts = 0;
      _lockedUntil = null;
    } catch (error) {
      if (error is VaultException) rethrow;
      throw VaultException('Could not create vault: $error');
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> unlockWithPin(String pin) async {
    if (!configured) throw VaultException('No vault has been set up yet.');
    if (_lockedUntil != null && DateTime.now().isBefore(_lockedUntil!)) {
      final int wait = _lockedUntil!.difference(DateTime.now()).inSeconds + 1;
      throw VaultException('Too many attempts. Try again in ${wait}s.');
    }
    _setBusy(true);
    try {
      await engine.ensureInitialized();
      final String salt = _prefs.getString(_kSalt)!;
      final String expected = _prefs.getString(_kPinHash)!;
      final int iterations = _prefs.getInt(_kIterations) ?? pinIterations;
      final String hash =
          await engine.pinHash(pin: pin, saltHex: salt, iterations: iterations);
      if (!_constantTimeEquals(hash, expected)) {
        _failedAttempts++;
        if (_failedAttempts >= maxFailedAttempts) {
          _lockedUntil = DateTime.now().add(attemptCooldown);
          _failedAttempts = 0;
        }
        notifyListeners();
        return false;
      }
      final Uint8List key = await _unwrapKey(hash);
      _key = key;
      _failedAttempts = 0;
      _lockedUntil = null;
      _lastActivity = DateTime.now();
      return true;
    } on VaultException {
      rethrow;
    } catch (error) {
      throw VaultException('Unlock failed: $error');
    } finally {
      _setBusy(false);
    }
  }

  Future<Uint8List> _unwrapKey(String pinHashHex) async {
    final String mode = _prefs.getString(_kMode) ?? 'pin';
    final String wrapped = _prefs.getString(_kWrapped) ?? '';
    if (wrapped.isEmpty) throw VaultException('Vault key material is missing.');
    if (mode == 'keystore') {
      final String? b64 = await bridge.unwrapVaultKey(wrapped);
      if (b64 == null || b64.isEmpty) {
        throw VaultException(
          'Android Keystore could not unwrap the vault key. The vault key may have been invalidated.',
        );
      }
      final Uint8List key = base64Decode(b64);
      if (key.length != 32) throw VaultException('Unwrapped vault key is invalid.');
      return key;
    }
    final Uint8List plain = await engine.vaultDecryptBytes(
      base64Decode(wrapped),
      _hexToBytes(pinHashHex),
    );
    if (plain.length != 32) throw VaultException('Vault key is invalid.');
    return Uint8List.fromList(plain);
  }

  Future<bool> canUseBiometrics() async {
    if (!configured || !keystoreWrap) return false;
    try {
      final bool supported = await _auth.isDeviceSupported();
      final bool biometrics = await _auth.canCheckBiometrics;
      return supported && biometrics;
    } catch (error) {
      debugPrint('Luma: biometric capability check failed: $error');
      return false;
    }
  }

  /// Prompts for a biometric and unlocks using the Keystore-wrapped key.
  Future<bool> unlockWithBiometrics() async {
    if (!configured || !keystoreWrap) return false;
    try {
      final bool ok = await _auth.authenticate(
        localizedReason: 'Unlock your Luma Vault',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );
      if (!ok) return false;
      final Uint8List key = await _unwrapKey('');
      _key = key;
      _lastActivity = DateTime.now();
      _failedAttempts = 0;
      _lockedUntil = null;
      notifyListeners();
      return true;
    } on PlatformException catch (error) {
      debugPrint('Luma: biometric auth failed: ${error.code} ${error.message}');
      return false;
    } catch (error) {
      debugPrint('Luma: biometric unlock failed: $error');
      return false;
    }
  }

  Future<void> changePin(String currentPin, String newPin) async {
    if (!configured) throw VaultException('No vault has been set up yet.');
    if (!isValidPin(newPin)) throw VaultException('Use a 4 to 8 digit PIN.');
    final Uint8List? keyBefore = _key;
    final bool wasUnlocked = keyBefore != null;
    final bool ok = wasUnlocked || await unlockWithPin(currentPin);
    if (!ok) throw VaultException('Current PIN is incorrect.');
    final Uint8List key = _requireKey();
    _setBusy(true);
    try {
      await engine.ensureInitialized();
      final String salt = await engine.randomSaltHex();
      final String hash =
          await engine.pinHash(pin: newPin, saltHex: salt, iterations: pinIterations);
      String mode;
      String wrapped;
      final String? keystoreBlob = await bridge.wrapVaultKey(base64Encode(key));
      if (keystoreBlob != null && keystoreBlob.isNotEmpty) {
        mode = 'keystore';
        wrapped = keystoreBlob;
      } else {
        mode = 'pin';
        wrapped = base64Encode(
          await engine.vaultEncryptBytes(key, _hexToBytes(hash)),
        );
      }
      await _prefs.setString(_kSalt, salt);
      await _prefs.setString(_kPinHash, hash);
      await _prefs.setString(_kMode, mode);
      await _prefs.setString(_kWrapped, wrapped);
      await _prefs.setInt(_kIterations, pinIterations);
    } finally {
      _setBusy(false);
    }
  }

  void lock() {
    final Uint8List? key = _key;
    if (key != null) key.fillRange(0, key.length, 0);
    _key = null;
    _lastActivity = null;
    _thumbCache.clear();
    _deleteTmpDir();
    notifyListeners();
  }

  Future<void> _deleteTmpDir() async {
    try {
      final Directory support = await getApplicationSupportDirectory();
      final Directory dir = Directory(p.join(support.path, 'luma', 'vault_tmp'));
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {}
  }

  /// Permanently erases the vault: every encrypted file, index row, wrapped
  /// key and Keystore entry. Callers must confirm with the user first.
  Future<void> resetVault() async {
    _setBusy(true);
    try {
      lock();
      final List<VaultEntryData> entries = await dao.vaultEntries();
      for (final VaultEntryData entry in entries) {
        await _deleteEntryFiles(entry);
        await dao.removeVault(entry.id);
      }
      try {
        final Directory dir = await _baseDir();
        if (await dir.exists()) await dir.delete(recursive: true);
      } catch (_) {}
      await _deleteTmpDir();
      await bridge.deleteVaultKey();
      await _prefs.remove(_kSalt);
      await _prefs.remove(_kPinHash);
      await _prefs.remove(_kIterations);
      await _prefs.remove(_kMode);
      await _prefs.remove(_kWrapped);
      await _prefs.remove(_kCreated);
    } finally {
      _setBusy(false);
    }
  }

  // -------------------------------------------------------------------
  // Vault contents
  // -------------------------------------------------------------------

  Future<List<VaultEntryData>> entries() => dao.vaultEntries();

  Future<Uint8List?> thumbnailFor(VaultEntryData entry) async {
    if (_key == null) return null;
    final Uint8List? hit = _thumbCache.remove(entry.id);
    if (hit != null) {
      _thumbCache[entry.id] = hit;
      return hit;
    }
    final String? path = entry.thumbPath;
    if (path == null || path.isEmpty) return null;
    try {
      final File file = File(path);
      if (!await file.exists()) return null;
      final Uint8List encrypted = await file.readAsBytes();
      final Uint8List plain = await engine.vaultDecryptBytes(encrypted, _key!);
      _thumbCache[entry.id] = plain;
      while (_thumbCache.length > 240) {
        _thumbCache.remove(_thumbCache.keys.first);
      }
      return plain;
    } catch (error) {
      debugPrint('Luma: vault thumbnail failed: $error');
      return null;
    }
  }

  /// Decrypts an image fully in memory for viewing.
  Future<Uint8List> decryptImageBytes(VaultEntryData entry) async {
    _requireKey();
    final File file = File(entry.encryptedPath);
    if (!await file.exists()) {
      throw VaultException('Encrypted file for "${entry.displayName}" is missing.');
    }
    final Uint8List encrypted = await file.readAsBytes();
    try {
      final Uint8List plain = await engine.vaultDecryptBytes(encrypted, _key!);
      if (entry.originalHash != null && entry.originalHash!.isNotEmpty) {
        // Optional integrity hint: the authenticated tag already guarantees
        // integrity; the stored hash is used for import/export verification.
      }
      return plain;
    } catch (error) {
      throw VaultException('Could not decrypt "${entry.displayName}": $error');
    }
  }

  /// Decrypts a video to a cache file for ExoPlayer. Deleted on lock.
  Future<File> decryptVideoToTemp(VaultEntryData entry) async {
    _requireKey();
    final Directory tmp = await _tmpDir();
    final String ext = extensionForMime(entry.mimeType);
    final File out = File(p.join(tmp.path, '${entry.id}.$ext'));
    if (await out.exists() && await out.length() == entry.sizeBytes) return out;
    await engine.vaultDecryptFile(
      srcPath: entry.encryptedPath,
      dstPath: out.path,
      key: _key!,
    );
    return out;
  }

  Future<VaultImportResult> importAssets(
    List<AssetEntity> assets, {
    bool deleteOriginals = true,
    void Function(int done, int total)? onProgress,
  }) async {
    final Uint8List key = _requireKey();
    await engine.ensureInitialized();
    final Directory dir = await _baseDir();
    int imported = 0;
    int kept = 0;
    final List<String> failures = <String>[];
    for (int i = 0; i < assets.length; i++) {
      final AssetEntity asset = assets[i];
      final String label = asset.title ?? asset.id;
      final String id = 'v_${DateTime.now().microsecondsSinceEpoch}_${asset.id}';
      final String? tempSrcPath = null;
      String? encryptedPath;
      String? thumbPath;
      try {
        if (asset.type != AssetType.image && asset.type != AssetType.video) {
          throw VaultException('Unsupported media type.');
        }
        final bool isVideo = asset.type == AssetType.video;
        final String mime = asset.mimeType ?? (isVideo ? 'video/mp4' : 'image/jpeg');
        encryptedPath = p.join(dir.path, '$id.luma');
        final File? source = await safeAssetFile(asset, origin: true);
        late final String encryptHash;
        late final int plainSize;
        if (source != null) {
          final outcome = await engine.vaultEncryptFile(
            srcPath: source.path,
            dstPath: encryptedPath,
            key: key,
          );
          encryptHash = outcome.plainHash;
          plainSize = outcome.plainSize;
        } else {
          final Uint8List? bytes = await safeAssetBytes(asset, origin: true);
          if (bytes == null || bytes.isEmpty) {
            throw VaultException('Could not read the original file.');
          }
          final Directory tmp = await _tmpDir();
          final File temp = File('${tmp.path}/$id.src');
          await temp.writeAsBytes(bytes, flush: true);
          try {
            final outcome = await engine.vaultEncryptFile(
              srcPath: temp.path,
              dstPath: encryptedPath,
              key: key,
            );
            encryptHash = outcome.plainHash;
            plainSize = outcome.plainSize;
          } finally {
            try {
              if (await temp.exists()) await temp.delete();
            } catch (_) {}
          }
        }
        // Verify before anything is indexed or (optionally) deleted.
        final String verified = await engine.vaultVerifyFile(
          encryptedPath: encryptedPath,
          key: key,
        );
        if (verified != encryptHash) {
          throw VaultException('Encrypted copy failed verification.');
        }
        try {
          final Uint8List? thumbData = await asset.thumbnailDataWithSize(
            const ThumbnailSize.square(384),
            quality: 82,
          );
          if (thumbData != null && thumbData.isNotEmpty) {
            final Uint8List sealed =
                await engine.vaultEncryptBytes(thumbData, key);
            thumbPath = p.join(dir.path, '$id.thumb');
            await File(thumbPath).writeAsBytes(sealed, flush: true);
          }
        } catch (error) {
          debugPrint('Luma: vault thumbnail encryption skipped: $error');
          thumbPath = null;
        }
        await dao.insertVault(
          VaultEntryCompanion.insert(
            id: id,
            displayName: ensureMediaName(asset.title, mime, fallbackId: asset.id),
            mimeType: mime,
            isVideo: Value(isVideo),
            sizeBytes: Value(plainSize),
            createdAt: DateTime.now().millisecondsSinceEpoch,
            encryptedPath: encryptedPath,
            thumbPath: Value(thumbPath),
            width: Value(asset.width > 0 ? asset.width : null),
            height: Value(asset.height > 0 ? asset.height : null),
            durationMs: Value(isVideo ? asset.videoDuration.inMilliseconds : null),
            originalHash: Value(encryptHash),
          ),
        );
        imported++;
        thumbnails.evict(asset.id);
        if (deleteOriginals) {
          try {
            final List<String> deleted =
                await PhotoManager.editor.deleteWithIds(<String>[asset.id]);
            if (!deleted.contains(asset.id)) {
              kept++;
              failures.add(
                '"$label" is safe in the vault, but the original could not be removed from the gallery.',
              );
            }
          } catch (error) {
            kept++;
            failures.add(
              '"$label" is safe in the vault, but removing the original failed: $error',
            );
          }
        }
      } catch (error) {
        // Clean up partial files for failed imports.
        try {
          if (encryptedPath != null) {
            final File f = File(encryptedPath);
            if (await f.exists()) await f.delete();
          }
          if (thumbPath != null) {
            final File f = File(thumbPath);
            if (await f.exists()) await f.delete();
          }
        } catch (_) {}
        if (tempSrcPath != null) {
          try {
            final File f = File(tempSrcPath);
            if (await f.exists()) await f.delete();
          } catch (_) {}
        }
        failures.add('"$label": $error');
      }
      onProgress?.call(i + 1, assets.length);
    }
    notifyListeners();
    return VaultImportResult(
      imported: imported,
      keptOriginals: kept,
      failures: failures,
    );
  }

  /// Restores an item to the gallery. When [removeFromVault] is true the
  /// encrypted copy is deleted only after the gallery save is confirmed.
  Future<AssetEntity> exportEntry(
    VaultEntryData entry, {
    bool removeFromVault = false,
  }) async {
    _requireKey();
    await engine.ensureInitialized();
    final Directory tmp = await _tmpDir();
    final String ext = extensionForMime(entry.mimeType);
    final File temp = File(p.join(tmp.path, 'export_${entry.id}.$ext'));
    AssetEntity? saved;
    try {
      await engine.vaultDecryptFile(
        srcPath: entry.encryptedPath,
        dstPath: temp.path,
        key: _key!,
      );
      final String name = ensureMediaName(entry.displayName, entry.mimeType);
      if (entry.isVideo) {
        saved = await PhotoManager.editor.saveVideo(temp, title: name);
      } else {
        final Uint8List bytes = await temp.readAsBytes();
        saved = await PhotoManager.editor.saveImage(
          bytes,
          filename: name,
          title: name,
        );
      }
    } catch (error) {
      if (error is VaultException) rethrow;
      throw VaultException('Could not restore "${entry.displayName}": $error');
    } finally {
      try {
        if (await temp.exists()) await temp.delete();
      } catch (_) {}
    }
    if (saved.id.isEmpty) {
      throw VaultException('The gallery did not accept "${entry.displayName}".');
    }
    if (removeFromVault) {
      await deleteEntry(entry);
    }
    return saved;
  }

  Future<void> deleteEntry(VaultEntryData entry) async {
    await _deleteEntryFiles(entry);
    await dao.removeVault(entry.id);
    _thumbCache.remove(entry.id);
    notifyListeners();
  }

  Future<void> _deleteEntryFiles(VaultEntryData entry) async {
    for (final String? path in <String?>[entry.encryptedPath, entry.thumbPath]) {
      if (path == null || path.isEmpty) continue;
      try {
        final File file = File(path);
        if (await file.exists()) await file.delete();
      } catch (error) {
        debugPrint('Luma: could not delete vault file $path: $error');
      }
    }
  }

  @override
  void dispose() {
    final Uint8List? key = _key;
    if (key != null) key.fillRange(0, key.length, 0);
    _key = null;
    _thumbCache.clear();
    super.dispose();
  }
}

final Provider<VaultService> vaultServiceProvider = Provider<VaultService>((Ref ref) {
  final VaultService service = VaultService(
    prefs: ref.watch(sharedPreferencesProvider),
    dao: ref.watch(daoProvider),
    engine: ref.watch(rustEngineProvider),
    bridge: ref.watch(platformBridgeProvider),
    thumbnails: ref.watch(thumbnailCacheProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

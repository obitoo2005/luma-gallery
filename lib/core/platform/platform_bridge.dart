import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Dart side of the custom Android platform channel.
/// Every method degrades gracefully when the platform is unavailable
/// (tests, desktop, or unsupported API levels).
class PlatformBridge {
  PlatformBridge._();

  static final PlatformBridge instance = PlatformBridge._();
  static const MethodChannel _platform =
      MethodChannel('com.luma.gallery/platform');
  static const MethodChannel _vault = MethodChannel('com.luma.gallery/vault');

  bool get isAndroid => !kIsWeb && Platform.isAndroid;

  Future<Map<String, Object?>?> deviceProfile() async {
    if (!isAndroid) return null;
    try {
      return await _platform
          .invokeMapMethod<String, Object?>('getDeviceProfile');
    } on PlatformException catch (error) {
      debugPrint('Luma: deviceProfile failed: $error');
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Prevents screenshots and screen recording (used on vault screens).
  Future<void> setSecureScreen(bool enabled) async {
    if (!isAndroid) return;
    try {
      await _platform.invokeMethod<void>('setSecureScreen', <String, Object>{
        'enabled': enabled,
      });
    } on PlatformException catch (error) {
      debugPrint('Luma: setSecureScreen failed: $error');
    } on MissingPluginException {
      // Not available (tests / unsupported platform).
    }
  }

  Future<bool> setWallpaperFromPath(String path) async {
    if (!isAndroid) return false;
    try {
      final bool? ok = await _platform.invokeMethod<bool>(
        'setWallpaperFromPath',
        <String, Object>{'path': path},
      );
      return ok == true;
    } on PlatformException catch (error) {
      debugPrint('Luma: setWallpaper failed: $error');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> openWith(String path, String mime) async {
    if (!isAndroid) return false;
    try {
      final bool? ok = await _platform.invokeMethod<bool>(
        'openWith',
        <String, Object>{'path': path, 'mime': mime},
      );
      return ok == true;
    } on PlatformException catch (error) {
      debugPrint('Luma: openWith failed: $error');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> openAppSettings() async {
    if (!isAndroid) return;
    try {
      await _platform.invokeMethod<void>('openAppSettings');
    } on PlatformException catch (_) {
    } on MissingPluginException catch (_) {}
  }

  /// Writes bytes into MediaStore (Pictures/Movies > Luma Gallery).
  /// Returns the new content URI, or null on failure.
  Future<String?> saveToMedia({
    required Uint8List bytes,
    required String name,
    required String mime,
    bool isVideo = false,
  }) async {
    if (!isAndroid) return null;
    try {
      return await _platform.invokeMethod<String>(
        'saveToMedia',
        <String, Object>{
          'bytes': bytes,
          'name': name,
          'mime': mime,
          'isVideo': isVideo,
        },
      );
    } on PlatformException catch (error) {
      debugPrint('Luma: saveToMedia failed: $error');
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Replaces the bytes behind an existing MediaStore URI. On Android 11+
  /// the first call may present the system write-consent dialog.
  Future<bool> replaceMedia({
    required String uri,
    required Uint8List bytes,
    required String mime,
    bool isVideo = false,
  }) async {
    if (!isAndroid) return false;
    try {
      final bool? ok = await _platform.invokeMethod<bool>(
        'replaceMedia',
        <String, Object>{
          'uri': uri,
          'bytes': bytes,
          'mime': mime,
          'isVideo': isVideo,
        },
      );
      return ok == true;
    } on PlatformException catch (error) {
      debugPrint('Luma: replaceMedia failed: ${error.code} ${error.message}');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Sets the window brightness (0.01–1.0). Used by the video player's
  /// vertical left-side gesture.
  Future<bool> setScreenBrightness(double value) async {
    if (!isAndroid) return false;
    try {
      final bool? ok = await _platform.invokeMethod<bool>(
        'setScreenBrightness',
        <String, Object>{'value': value.clamp(0.01, 1.0)},
      );
      return ok == true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Sets the media stream volume (0.0–1.0). Used by the video player's
  /// vertical right-side gesture.
  Future<bool> setVolume(double value) async {
    if (!isAndroid) return false;
    try {
      final bool? ok = await _platform.invokeMethod<bool>(
        'setVolume',
        <String, Object>{'value': value.clamp(0.0, 1.0)},
      );
      return ok == true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> enterPictureInPicture({
    int width = 16,
    int height = 9,
  }) async {
    if (!isAndroid) return false;
    try {
      final bool? ok = await _platform.invokeMethod<bool>(
        'enterPip',
        <String, Object>{'width': width, 'height': height},
      );
      return ok == true;
    } on PlatformException catch (_) {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> isPipSupported() async {
    if (!isAndroid) return false;
    try {
      return await _platform.invokeMethod<bool>('isPipSupported') ?? false;
    } on PlatformException catch (_) {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Captures a video frame at [timeMs] into app cache; returns its path.
  Future<String?> captureVideoFrame(String path, int timeMs) async {
    if (!isAndroid) return null;
    try {
      return await _platform.invokeMethod<String>(
        'captureVideoFrame',
        <String, Object>{'path': path, 'timeMs': timeMs},
      );
    } on PlatformException catch (error) {
      debugPrint('Luma: captureVideoFrame failed: $error');
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<StorageBreakdown?> storageBreakdown() async {
    if (!isAndroid) return null;
    try {
      final Map<String, Object?>? raw =
          await _platform.invokeMapMethod<String, Object?>(
              'getStorageBreakdown');
      if (raw == null) return null;
      return StorageBreakdown(
        totalBytes: (raw['totalBytes'] as num?)?.toInt() ?? 0,
        freeBytes: (raw['freeBytes'] as num?)?.toInt() ?? 0,
        imageBytes: (raw['imageBytes'] as num?)?.toInt() ?? 0,
        imageCount: (raw['imageCount'] as num?)?.toInt() ?? 0,
        videoBytes: (raw['videoBytes'] as num?)?.toInt() ?? 0,
        videoCount: (raw['videoCount'] as num?)?.toInt() ?? 0,
      );
    } on PlatformException catch (error) {
      debugPrint('Luma: storageBreakdown failed: $error');
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  // --- Vault keystore key wrapping ---------------------------------------

  Future<String?> wrapVaultKey(String base64Key) async {
    if (!isAndroid) return null;
    try {
      return await _vault.invokeMethod<String>(
          'wrapKey', <String, Object>{'key': base64Key});
    } on PlatformException catch (error) {
      debugPrint('Luma: wrapVaultKey failed: $error');
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<String?> unwrapVaultKey(String wrappedBase64) async {
    if (!isAndroid) return null;
    try {
      return await _vault.invokeMethod<String>(
          'unwrapKey', <String, Object>{'wrapped': wrappedBase64});
    } on PlatformException catch (error) {
      debugPrint('Luma: unwrapVaultKey failed: $error');
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<bool> vaultKeyExists() async {
    if (!isAndroid) return false;
    try {
      return await _vault.invokeMethod<bool>('keyExists') ?? false;
    } on PlatformException catch (_) {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> deleteVaultKey() async {
    if (!isAndroid) return;
    try {
      await _vault.invokeMethod<void>('deleteKey');
    } on PlatformException catch (_) {
    } on MissingPluginException catch (_) {}
  }
}

@immutable
class StorageBreakdown {
  const StorageBreakdown({
    required this.totalBytes,
    required this.freeBytes,
    required this.imageBytes,
    required this.imageCount,
    required this.videoBytes,
    required this.videoCount,
  });

  final int totalBytes;
  final int freeBytes;
  final int imageBytes;
  final int imageCount;
  final int videoBytes;
  final int videoCount;
}

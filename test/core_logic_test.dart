import 'package:flutter_test/flutter_test.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:luma_gallery/core/utils/formatters.dart';
import 'package:luma_gallery/data/settings/app_settings.dart';
import 'package:luma_gallery/data/settings/settings_repository.dart';
import 'package:luma_gallery/design_system/components/media_grid.dart';
import 'package:luma_gallery/services/editor/editor_export.dart';
import 'package:luma_gallery/services/editor/editor_state.dart';
import 'package:luma_gallery/services/library/library_providers.dart';
import 'package:luma_gallery/services/media/media_actions_service.dart';
import 'package:luma_gallery/services/media/media_filters.dart';
import 'package:luma_gallery/services/vault/vault_service.dart';

AssetEntity _fakeAsset({
  String id = '1',
  String title = 'IMG_001.jpg',
  String? relativePath = 'DCIM/Camera/',
  int typeInt = 1,
  int width = 1920,
  int height = 1080,
  int orientation = 0,
  int? createDateSecond,
  String? mimeType = 'image/jpeg',
}) {
  return AssetEntity(
    id: id,
    typeInt: typeInt,
    width: width,
    height: height,
    title: title,
    relativePath: relativePath,
    orientation: orientation,
    createDateSecond: createDateSecond ?? 1700000000,
    mimeType: mimeType,
  );
}

void main() {
  group('Settings & persistence', () {
    test('round-trips JSON and clamps out-of-range fields safely', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final SettingsRepository repo = SettingsRepository(prefs);

      const AppSettings custom = AppSettings(
        themeMode: LumaThemeMode.amoled,
        amoled: true,
        gridColumns: 5,
        sortField: SortField.size,
        sortAscending: true,
        slideshowSeconds: 10,
        vaultLockSeconds: 120,
      );
      await repo.save(custom);
      final AppSettings loaded = repo.load();

      expect(loaded, custom);
      expect(AppSettings.decode('corrupt{json'), const AppSettings());
      final AppSettings clamped = AppSettings.fromJson(<String, Object?>{
        'gridColumns': 99,
        'thumbnailQuality': 5,
        'cacheLimitMb': 999999,
      });
      expect(clamped.gridColumns, 6);
      expect(clamped.thumbnailQuality, 40);
      expect(clamped.cacheLimitMb, 4096);
    });
  });

  group('Media permission mapping & sorting/grouping', () {
    test('maps PhotoManager PermissionState values accurately', () {
      expect(
        accessFromPermission(PermissionState.authorized),
        MediaAccess.authorized,
      );
      expect(
        accessFromPermission(PermissionState.limited),
        MediaAccess.limited,
      );
      expect(
        accessFromPermission(PermissionState.denied),
        MediaAccess.denied,
      );
      expect(
        accessFromPermission(PermissionState.restricted),
        MediaAccess.denied,
      );
      expect(
        accessFromPermission(PermissionState.notDetermined),
        MediaAccess.denied,
      );
    });

    test('groups GridEntries into DateHeaders cleanly', () {
      final DateTime day1 = DateTime(2026, 6, 15);
      final DateTime day2 = DateTime(2026, 6, 14);
      final AssetEntity a1 = _fakeAsset(id: 'a1');
      final AssetEntity a2 = _fakeAsset(id: 'a2');
      final AssetEntity a3 = _fakeAsset(id: 'a3');

      final List<MediaSection> sections = buildMediaSections(<GridEntry>[
        DateHeader(day1),
        MediaItem(a1),
        MediaItem(a2),
        DateHeader(day2),
        MediaItem(a3),
      ]);

      expect(sections.length, 2);
      expect(sections[0].day, day1);
      expect(sections[0].items.length, 2);
      expect(sections[1].day, day2);
      expect(sections[1].items.length, 1);
    });
  });

  group('Formatters & media filters', () {
    test('formats bytes, durations, dates, and EXIF metrics', () {
      expect(formatBytes(512), '512 B');
      expect(formatBytes(1024 * 1024 * 5), '5.0 MB');
      expect(formatDuration(const Duration(minutes: 2, seconds: 5)), '2:05');
      expect(formatExposure(0.008), '1/125 s');
      expect(formatAperture(1.8), 'f/1.8');
      expect(formatFocalLength(24), '24 mm');

      final DateTime now = DateTime(2026, 12, 18, 12);
      expect(formatDateGroup(now, now: now), 'Today');
      expect(
        formatDateGroup(now.subtract(const Duration(days: 1)), now: now),
        'Yesterday',
      );
    });

    test('classifies screenshots, downloads, screen recordings, orientations, and On This Day',
        () {
      final AssetEntity screenshot = _fakeAsset(
        title: 'Screenshot_20261218.png',
        relativePath: 'Pictures/Screenshots/',
      );
      final AssetEntity download = _fakeAsset(
        title: 'wallpaper.jpg',
        relativePath: 'Download/',
      );
      final AssetEntity screenRec = _fakeAsset(
        typeInt: 2,
        title: 'Screen_Recording_01.mp4',
        relativePath: 'Movies/ScreenRecorder/',
        mimeType: 'video/mp4',
      );
      final AssetEntity portrait = _fakeAsset(width: 1080, height: 1920);
      final AssetEntity rotatedPortrait =
          _fakeAsset(width: 1920, height: 1080, orientation: 90);
      final AssetEntity landscape = _fakeAsset(width: 1920, height: 1080);

      expect(isScreenshotAsset(screenshot), isTrue);
      expect(isDownloadAsset(download), isTrue);
      expect(isScreenRecordingAsset(screenRec), isTrue);
      expect(isPortraitOrientationAsset(portrait), isTrue);
      expect(isPortraitOrientationAsset(rotatedPortrait), isTrue);
      expect(isLandscapeOrientationAsset(landscape), isTrue);
      expect(isLargeAsset(landscape, 30 * 1024 * 1024), isTrue);

      final DateTime today = DateTime(2026, 12, 18);
      final AssetEntity lastYearSameDay = _fakeAsset(
        createDateSecond: DateTime(2024, 12, 18, 15).millisecondsSinceEpoch ~/ 1000,
      );
      expect(isOnThisDay(lastYearSameDay, now: today), isTrue);
    });
  });

  group('Editor state, export naming & vault/tags validation', () {
    test('tracks edits, presets, replace format checks and export names', () {
      const EditorState base = EditorState();
      expect(base.hasEdits, isFalse);

      final EditorState preset = base.applyPreset(kFilterPresets[1]);
      expect(preset.hasEdits, isTrue);
      expect(preset.presetId, 'vivid');

      final EditorState cropped = base.copyWith(cropLeft: 0.1, cropRight: 0.9);
      expect(cropped.hasCrop, isTrue);
      expect(cropped.hasTransform, isTrue);

      final AssetEntity jpg = _fakeAsset(title: 'holiday.jpg', mimeType: 'image/jpeg');
      final AssetEntity heic = _fakeAsset(title: 'shot.heic', mimeType: 'image/heic');

      expect(EditorExportService.canReplaceInPlace(jpg, 'jpeg'), isTrue);
      expect(EditorExportService.canReplaceInPlace(jpg, 'png'), isFalse);
      expect(EditorExportService.replaceFormatFor(heic), isNull);
      expect(EditorExportService.editedFileName(jpg, 'webp'), 'holiday_luma.webp');
    });

    test('validates vault PINs and normalizes tags', () {
      expect(VaultService.isValidPin('1234'), isTrue);
      expect(VaultService.isValidPin('12345678'), isTrue);
      expect(VaultService.isValidPin('123'), isFalse);
      expect(VaultService.isValidPin('12ab'), isFalse);

      expect(
        MediaActions.normalizeTags(<String>['  Travel ', 'travel', '', 'Family   Trip']),
        <String>['Travel', 'Family Trip'],
      );
    });
  });
}

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../app/route_args.dart';
import '../../core/utils/formatters.dart';
import '../../data/db/app_database.dart';
import '../../data/settings/settings_repository.dart';
import '../../design_system/components/glass_controls.dart';
import '../../design_system/components/media_grid.dart';
import '../../design_system/theme/luma_colors.dart';
import '../../services/library/library_providers.dart';
import '../../services/media/media_repository.dart';
import '../../services/vault/vault_service.dart';
import '../shared/batch_actions_sheet.dart';

class VaultScreen extends ConsumerStatefulWidget {
  const VaultScreen({super.key});

  @override
  ConsumerState<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends ConsumerState<VaultScreen> {
  final TextEditingController _pinCtrl = TextEditingController();
  final TextEditingController _confirmPinCtrl = TextEditingController();
  String? _authError;
  bool _biometricsAvailable = false;
  List<VaultEntryData> _entries = <VaultEntryData>[];
  bool _loadingEntries = false;
  Timer? _idleTimer;

  @override
  void initState() {
    super.initState();
    ref.read(platformBridgeProvider).setSecureScreen(true);
    Future<void>.microtask(_initAuth);
    _idleTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      final int limit = ref.read(settingsProvider).vaultLockSeconds;
      final VaultService vault = ref.read(vaultServiceProvider);
      if (vault.unlocked) {
        vault.lockIfIdle(limit);
      }
    });
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    _pinCtrl.dispose();
    _confirmPinCtrl.dispose();
    ref.read(platformBridgeProvider).setSecureScreen(false);
    super.dispose();
  }

  Future<void> _initAuth() async {
    final VaultService vault = ref.read(vaultServiceProvider);
    final bool bio = await vault.canUseBiometrics();
    if (mounted) setState(() => _biometricsAvailable = bio);
    if (vault.unlocked) {
      await _loadEntries();
    } else if (vault.configured &&
        bio &&
        ref.read(settingsProvider).vaultBiometrics) {
      final bool ok = await vault.unlockWithBiometrics();
      if (ok && mounted) await _loadEntries();
    }
  }

  Future<void> _loadEntries() async {
    setState(() => _loadingEntries = true);
    final List<VaultEntryData> rows =
        await ref.read(vaultServiceProvider).entries();
    if (mounted) {
      setState(() {
        _entries = rows;
        _loadingEntries = false;
      });
    }
  }

  Future<void> _setupVault() async {
    final String p1 = _pinCtrl.text.trim();
    final String p2 = _confirmPinCtrl.text.trim();
    if (!VaultService.isValidPin(p1)) {
      setState(() => _authError = 'Enter a 4 to 8 digit PIN.');
      return;
    }
    if (p1 != p2) {
      setState(() => _authError = 'PINs do not match.');
      return;
    }
    setState(() => _authError = null);
    try {
      await ref.read(vaultServiceProvider).setup(p1);
      _pinCtrl.clear();
      _confirmPinCtrl.clear();
      await _loadEntries();
    } catch (e) {
      if (mounted) setState(() => _authError = '$e');
    }
  }

  Future<void> _unlockWithPin() async {
    setState(() => _authError = null);
    try {
      final bool ok =
          await ref.read(vaultServiceProvider).unlockWithPin(_pinCtrl.text);
      if (!mounted) return;
      if (ok) {
        _pinCtrl.clear();
        await _loadEntries();
      } else {
        setState(() => _authError = 'Incorrect PIN.');
      }
    } catch (e) {
      if (mounted) setState(() => _authError = '$e');
    }
  }

  Future<void> _importFromGallery() async {
    final MediaRepository repo = ref.read(mediaRepositoryProvider);
    final List<AssetEntity> recent = await repo.fetchPage(
      page: 0,
      pageSize: 120,
      query: const MediaFilterQuery(),
    );
    if (!mounted) return;
    if (recent.isEmpty) {
      showLumaSnack(context, 'No accessible gallery items to import.');
      return;
    }
    final Set<String> chosen = <String>{};
    await showLumaSheet<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheet) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SheetHeader(
                  title: 'Import to Private Vault',
                  subtitle: '${chosen.length} selected',
                  icon: Icons.lock_outline_rounded,
                  trailing: FilledButton(
                    onPressed: chosen.isEmpty
                        ? null
                        : () async {
                            Navigator.pop(sheetCtx);
                            final List<AssetEntity> assets = recent
                                .where((AssetEntity a) => chosen.contains(a.id))
                                .toList(growable: false);
                            await importToVaultFlow(context, ref, assets);
                            await _loadEntries();
                          },
                    child: const Text('Import'),
                  ),
                ),
                SizedBox(
                  height: 360,
                  child: GridView.builder(
                    padding: const EdgeInsets.all(6),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 4,
                      crossAxisSpacing: 4,
                    ),
                    itemCount: recent.length,
                    itemBuilder: (BuildContext context, int i) {
                      final AssetEntity a = recent[i];
                      return MediaThumbnailTile(
                        asset: a,
                        thumbSize: 220,
                        isFavorite: false,
                        selected: chosen.contains(a.id),
                        selectionMode: true,
                        heroPrefix: 'vault-pick-${a.id}',
                        onTap: () {
                          setSheet(() {
                            if (!chosen.remove(a.id)) chosen.add(a.id);
                          });
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _openEntry(VaultEntryData entry) async {
    final VaultService vault = ref.read(vaultServiceProvider);
    vault.recordActivity();
    if (entry.isVideo) {
      try {
        final File tempVideo = await vault.decryptVideoToTemp(entry);
        if (!mounted) return;
        await context.push(
          '/video',
          extra: VideoRouteArgs(
            localFile: tempVideo,
            title: entry.displayName,
          ),
        );
      } catch (e) {
        if (mounted) showLumaSnack(context, '$e', error: true);
      }
      return;
    }

    try {
      final Uint8List plain = await vault.decryptImageBytes(entry);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext ctx) => Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              title: Text(entry.displayName),
              actions: <Widget>[
                IconButton(
                  tooltip: 'Restore to gallery',
                  icon: const Icon(Icons.restore_page_outlined),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await _exportEntry(entry, remove: true);
                  },
                ),
                IconButton(
                  tooltip: 'Delete permanently',
                  icon: Icon(
                    Icons.delete_forever_rounded,
                    color: context.lumaColors.danger,
                  ),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await _deleteEntry(entry);
                  },
                ),
              ],
            ),
            body: Center(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 5,
                child: Image.memory(plain, fit: BoxFit.contain),
              ),
            ),
          ),
        ),
      );
    } catch (e) {
      if (mounted) showLumaSnack(context, '$e', error: true);
    }
  }

  Future<void> _exportEntry(VaultEntryData entry, {required bool remove}) async {
    try {
      await ref
          .read(vaultServiceProvider)
          .exportEntry(entry, removeFromVault: remove);
      ref.read(libraryRevisionProvider.notifier).state++;
      await _loadEntries();
      if (mounted) {
        showLumaSnack(
          context,
          remove
              ? 'Restored "${entry.displayName}" to gallery.'
              : 'Exported copy of "${entry.displayName}" to gallery.',
        );
      }
    } catch (e) {
      if (mounted) showLumaSnack(context, '$e', error: true);
    }
  }

  Future<void> _deleteEntry(VaultEntryData entry) async {
    final bool ok = await showLumaConfirm(
      context: context,
      title: 'Delete "${entry.displayName}"?',
      message: 'This encrypted item will be permanently erased.',
      confirmLabel: 'Delete forever',
      destructive: true,
    );
    if (!ok) return;
    await ref.read(vaultServiceProvider).deleteEntry(entry);
    await _loadEntries();
  }

  Future<void> _changePinFlow() async {
    final TextEditingController curCtrl = TextEditingController();
    final TextEditingController newCtrl = TextEditingController();
    String? err;
    final bool? ok = await showLumaDialog<bool>(
      context: context,
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setDlg) {
            return GlassDialog(
              title: 'Change Vault PIN',
              icon: Icons.pin_outlined,
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    try {
                      await ref
                          .read(vaultServiceProvider)
                          .changePin(curCtrl.text, newCtrl.text);
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    } catch (e) {
                      if (ctx.mounted) setDlg(() => err = '$e');
                    }
                  },
                  child: const Text('Update PIN'),
                ),
              ],
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TextField(
                    controller: curCtrl,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 8,
                    decoration: const InputDecoration(labelText: 'Current PIN'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: newCtrl,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 8,
                    decoration: InputDecoration(
                      labelText: 'New 4–8 digit PIN',
                      errorText: err,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    curCtrl.dispose();
    newCtrl.dispose();
    if (ok == true && mounted) showLumaSnack(context, 'Vault PIN updated.');
  }

  Future<void> _resetVaultFlow() async {
    final bool ok = await showLumaConfirm(
      context: context,
      title: 'Erase entire Private Vault?',
      message:
          'All encrypted files, thumbnails and vault keys will be permanently destroyed. This cannot be undone.',
      confirmLabel: 'Erase vault',
      destructive: true,
    );
    if (!ok || !mounted) return;
    await ref.read(vaultServiceProvider).resetVault();
    if (mounted) {
      setState(() => _entries = <VaultEntryData>[]);
      showLumaSnack(context, 'Private Vault erased.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final VaultService vault = ref.watch(vaultServiceProvider);
    final LumaColors luma = context.lumaColors;

    return AnimatedBuilder(
      animation: vault,
      builder: (BuildContext context, Widget? _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Private Vault'),
            actions: <Widget>[
              if (vault.unlocked) ...<Widget>[
                IconButton(
                  tooltip: 'Import from gallery',
                  onPressed: _importFromGallery,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                ),
                IconButton(
                  tooltip: 'Lock vault',
                  onPressed: () {
                    vault.lock();
                    setState(() => _entries = <VaultEntryData>[]);
                  },
                  icon: const Icon(Icons.lock_outline_rounded),
                ),
                PopupMenuButton<String>(
                  onSelected: (String v) {
                    if (v == 'pin') _changePinFlow();
                    if (v == 'reset') _resetVaultFlow();
                  },
                  itemBuilder: (_) => const <PopupMenuEntry<String>>[
                    PopupMenuItem<String>(
                      value: 'pin',
                      child: Text('Change PIN'),
                    ),
                    PopupMenuItem<String>(
                      value: 'reset',
                      child: Text('Erase & reset vault'),
                    ),
                  ],
                ),
              ],
            ],
          ),
          body: !vault.configured
              ? _buildSetup(context, luma, vault)
              : !vault.unlocked
                  ? _buildUnlock(context, luma, vault)
                  : _buildUnlockedGrid(context, luma, vault),
        );
      },
    );
  }

  Widget _buildSetup(BuildContext context, LumaColors luma, VaultService vault) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LumaCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(Icons.shield_outlined, color: luma.accent, size: 28),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Create your Private Vault',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '• Media is encrypted locally with AES-256-GCM.\n'
                  '• Keys are protected by Android Keystore when supported.\n'
                  '• Screenshots and recent-app previews are blocked while open.\n'
                  '• Important: If you forget your PIN or reset device security, encrypted files cannot be recovered.',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: luma.textSecondary, height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _pinCtrl,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 8,
            decoration: const InputDecoration(labelText: 'Choose 4–8 digit PIN'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _confirmPinCtrl,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 8,
            decoration: InputDecoration(
              labelText: 'Confirm PIN',
              errorText: _authError,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: vault.busy ? null : _setupVault,
            icon: const Icon(Icons.lock_rounded),
            label: Text(vault.busy ? 'Creating vault…' : 'Create Vault'),
          ),
        ],
      ),
    );
  }

  Widget _buildUnlock(
    BuildContext context,
    LumaColors luma,
    VaultService vault,
  ) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: LumaCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Icon(Icons.lock_rounded, size: 42, color: luma.accent),
                const SizedBox(height: 12),
                Text(
                  'Private Vault is locked',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _pinCtrl,
                  autofocus: true,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 8,
                  decoration: InputDecoration(
                    labelText: 'Enter PIN',
                    errorText: _authError,
                  ),
                  onSubmitted: (_) => _unlockWithPin(),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: vault.busy ? null : _unlockWithPin,
                  child: Text(vault.busy ? 'Unlocking…' : 'Unlock'),
                ),
                if (_biometricsAvailable &&
                    ref.watch(settingsProvider).vaultBiometrics) ...<Widget>[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final bool ok = await vault.unlockWithBiometrics();
                      if (ok && mounted) await _loadEntries();
                    },
                    icon: const Icon(Icons.fingerprint_rounded),
                    label: const Text('Unlock with biometrics'),
                  ),
                ],
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _resetVaultFlow,
                  child: Text(
                    'Forgot PIN? Erase vault',
                    style: TextStyle(color: luma.danger),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUnlockedGrid(
    BuildContext context,
    LumaColors luma,
    VaultService vault,
  ) {
    if (_loadingEntries) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_entries.isEmpty) {
      return LumaEmptyState(
        icon: Icons.enhanced_encryption_outlined,
        title: 'Your vault is empty',
        message:
            'Import sensitive photos or videos to encrypt them with AES-256-GCM.',
        action: FilledButton.icon(
          onPressed: _importFromGallery,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: const Text('Import media'),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(6),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
      ),
      itemCount: _entries.length,
      itemBuilder: (BuildContext context, int i) {
        final VaultEntryData entry = _entries[i];
        return GestureDetector(
          onTap: () => _openEntry(entry),
          onLongPress: () => _showEntryMenu(entry),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                FutureBuilder<Uint8List?>(
                  future: vault.thumbnailFor(entry),
                  builder: (BuildContext ctx, AsyncSnapshot<Uint8List?> snap) {
                    if (snap.data != null) {
                      return Image.memory(snap.data!, fit: BoxFit.cover);
                    }
                    return ColoredBox(
                      color: luma.surfaceElevated,
                      child: const Icon(Icons.lock_outline_rounded),
                    );
                  },
                ),
                if (entry.isVideo)
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showEntryMenu(VaultEntryData entry) async {
    await showLumaSheet<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SheetHeader(
              title: entry.displayName,
              subtitle: formatBytes(entry.sizeBytes),
              icon: Icons.lock_outline_rounded,
            ),
            LumaCard(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 18),
              child: Column(
                children: <Widget>[
                  LumaListRow(
                    title: 'Restore to gallery (and remove from vault)',
                    leading: const Icon(Icons.restore_page_outlined),
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _exportEntry(entry, remove: true);
                    },
                  ),
                  LumaListRow(
                    title: 'Export copy to gallery',
                    leading: const Icon(Icons.copy_rounded),
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _exportEntry(entry, remove: false);
                    },
                  ),
                  LumaListRow(
                    title: 'Delete permanently',
                    danger: true,
                    divider: false,
                    leading: Icon(
                      Icons.delete_forever_rounded,
                      color: context.lumaColors.danger,
                    ),
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _deleteEntry(entry);
                    },
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

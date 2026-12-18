import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/formatters.dart';
import '../../data/db/app_database.dart';
import '../../design_system/components/glass_controls.dart';
import '../../design_system/theme/luma_colors.dart';
import '../../services/library/library_providers.dart' show daoProvider;
import '../../services/media/media_actions_service.dart';

class TrashScreen extends ConsumerStatefulWidget {
  const TrashScreen({super.key});

  @override
  ConsumerState<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends ConsumerState<TrashScreen> {
  List<TrashEntryData> _entries = <TrashEntryData>[];
  bool _loading = true;
  final Set<String> _selectedIds = <String>{};

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final List<TrashEntryData> rows =
        await ref.read(daoProvider).trashEntries();
    if (mounted) {
      setState(() {
        _entries = rows;
        _selectedIds.removeWhere(
          (String id) => !rows.any((TrashEntryData e) => e.id == id),
        );
        _loading = false;
      });
    }
  }

  Future<void> _restoreSelected() async {
    final MediaActions actions = ref.read(mediaActionsProvider);
    final List<TrashEntryData> targets = _entries
        .where((TrashEntryData e) => _selectedIds.contains(e.id))
        .toList(growable: false);
    int ok = 0;
    for (final TrashEntryData e in targets) {
      try {
        await actions.restoreFromTrash(e);
        ok++;
      } catch (_) {}
    }
    if (!mounted) return;
    showLumaSnack(
      context,
      ok == targets.length
          ? 'Restored $ok item(s) to gallery.'
          : 'Restored $ok of ${targets.length} item(s).',
      error: ok == 0 && targets.isNotEmpty,
    );
    setState(_selectedIds.clear);
    _load();
  }

  Future<void> _deleteForeverSelected() async {
    final List<TrashEntryData> targets = _entries
        .where((TrashEntryData e) => _selectedIds.contains(e.id))
        .toList(growable: false);
    final bool confirm = await showLumaConfirm(
      context: context,
      title: 'Delete ${targets.length} item(s) permanently?',
      message: 'This cannot be undone.',
      confirmLabel: 'Delete forever',
      destructive: true,
    );
    if (!confirm || !mounted) return;
    final MediaActions actions = ref.read(mediaActionsProvider);
    for (final TrashEntryData e in targets) {
      await actions.deleteForever(e);
    }
    if (!mounted) return;
    showLumaSnack(context, 'Permanently deleted ${targets.length} item(s).');
    setState(_selectedIds.clear);
    _load();
  }

  Future<void> _emptyTrash() async {
    if (_entries.isEmpty) return;
    final bool confirm = await showLumaConfirm(
      context: context,
      title: 'Empty Recently Deleted?',
      message:
          'All ${_entries.length} item(s) will be permanently erased from your device.',
      confirmLabel: 'Empty trash',
      destructive: true,
    );
    if (!confirm || !mounted) return;
    final int count = await ref.read(mediaActionsProvider).emptyTrash();
    if (!mounted) return;
    showLumaSnack(context, 'Permanently deleted $count item(s).');
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final LumaColors luma = context.lumaColors;
    final int totalBytes = _entries.fold<int>(
      0,
      (int sum, TrashEntryData e) => sum + e.sizeBytes,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _selectedIds.isNotEmpty
              ? '${_selectedIds.length} selected'
              : 'Recently Deleted',
        ),
        actions: <Widget>[
          if (_selectedIds.isNotEmpty) ...<Widget>[
            IconButton(
              tooltip: 'Restore',
              onPressed: _restoreSelected,
              icon: const Icon(Icons.restore_rounded),
            ),
            IconButton(
              tooltip: 'Delete forever',
              onPressed: _deleteForeverSelected,
              icon: Icon(Icons.delete_forever_rounded, color: luma.danger),
            ),
          ] else if (_entries.isNotEmpty)
            TextButton(
              onPressed: _emptyTrash,
              child: Text('Empty', style: TextStyle(color: luma.danger)),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _entries.isEmpty
              ? const LumaEmptyState(
                  icon: Icons.delete_outline_rounded,
                  title: 'Trash is empty',
                  message:
                      'Items you move to Recently Deleted appear here so you can restore them anytime.',
                )
              : Column(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: Row(
                        children: <Widget>[
                          Text(
                            '${_entries.length} items · ${formatBytes(totalBytes)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () {
                              setState(() {
                                if (_selectedIds.length == _entries.length) {
                                  _selectedIds.clear();
                                } else {
                                  _selectedIds
                                    ..clear()
                                    ..addAll(_entries.map((e) => e.id));
                                }
                              });
                            },
                            child: Text(
                              _selectedIds.length == _entries.length
                                  ? 'Deselect all'
                                  : 'Select all',
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                        itemCount: _entries.length,
                        itemBuilder: (BuildContext context, int i) {
                          final TrashEntryData entry = _entries[i];
                          final bool selected =
                              _selectedIds.contains(entry.id);
                          final DateTime deletedAt =
                              DateTime.fromMillisecondsSinceEpoch(
                            entry.deletedAt,
                          );
                          final int ageDays =
                              DateTime.now().difference(deletedAt).inDays;
                          final int remainingDays = (30 - ageDays).clamp(0, 30);

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: LumaCard(
                              radius: 18,
                              child: ListTile(
                                leading: Stack(
                                  children: <Widget>[
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: SizedBox(
                                        width: 52,
                                        height: 52,
                                        child: entry.isVideo
                                            ? ColoredBox(
                                                color: luma.surfaceElevated,
                                                child: const Icon(
                                                  Icons.videocam_outlined,
                                                ),
                                              )
                                            : Image.file(
                                                File(entry.storagePath),
                                                fit: BoxFit.cover,
                                                cacheWidth: 160,
                                                errorBuilder: (_, _, _) =>
                                                    ColoredBox(
                                                  color: luma.surfaceElevated,
                                                  child: const Icon(
                                                    Icons.broken_image_outlined,
                                                  ),
                                                ),
                                              ),
                                      ),
                                    ),
                                    if (selected)
                                      Positioned(
                                        right: 2,
                                        top: 2,
                                        child: CircleAvatar(
                                          radius: 9,
                                          backgroundColor: luma.accent,
                                          child: const Icon(
                                            Icons.check_rounded,
                                            size: 12,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                title: Text(
                                  entry.displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  '${formatBytes(entry.sizeBytes)} · ${relativeTime(deletedAt)} · $remainingDays d left',
                                ),
                                trailing: _selectedIds.isEmpty
                                    ? IconButton(
                                        tooltip: 'Restore',
                                        icon: const Icon(Icons.restore_rounded),
                                        onPressed: () async {
                                          try {
                                            await ref
                                                .read(mediaActionsProvider)
                                                .restoreFromTrash(entry);
                                            if (!context.mounted) return;
                                            showLumaSnack(
                                              context,
                                              'Restored "${entry.displayName}".',
                                            );
                                            _load();
                                          } catch (e) {
                                            if (!context.mounted) return;
                                            showLumaSnack(
                                              context,
                                              '$e',
                                              error: true,
                                            );
                                          }
                                        },
                                      )
                                    : null,
                                onTap: () {
                                  setState(() {
                                    if (!selected) {
                                      _selectedIds.add(entry.id);
                                    } else {
                                      _selectedIds.remove(entry.id);
                                    }
                                  });
                                },
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}

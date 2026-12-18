import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/route_args.dart';
import '../../data/db/app_database.dart';
import '../../design_system/components/glass_controls.dart';
import '../../design_system/theme/luma_colors.dart';
import '../../services/library/library_providers.dart';
import '../../services/media/media_actions_service.dart';
import '../shared/batch_actions_sheet.dart';
import '../shared/permission_gate.dart';

class _SmartItem {
  const _SmartItem(this.kind, this.title, this.subtitle, this.icon);
  final SmartCollectionKind kind;
  final String title;
  final String subtitle;
  final IconData icon;
}

const List<_SmartItem> _smartItems = <_SmartItem>[
  _SmartItem(
    SmartCollectionKind.favorites,
    'Favorites',
    'Starred photos & videos',
    Icons.favorite_outline_rounded,
  ),
  _SmartItem(
    SmartCollectionKind.recent,
    'Recently added',
    'Last 30 days',
    Icons.schedule_rounded,
  ),
  _SmartItem(
    SmartCollectionKind.memories,
    'Memories',
    'Grouped by month & year',
    Icons.auto_stories_outlined,
  ),
  _SmartItem(
    SmartCollectionKind.onThisDay,
    'On this day',
    'Past years on today\'s date',
    Icons.history_rounded,
  ),
  _SmartItem(
    SmartCollectionKind.screenshots,
    'Screenshots',
    'Captured screens',
    Icons.screenshot_rounded,
  ),
  _SmartItem(
    SmartCollectionKind.downloads,
    'Downloads',
    'Saved from web & apps',
    Icons.download_outlined,
  ),
  _SmartItem(
    SmartCollectionKind.videos,
    'Videos',
    'All video clips',
    Icons.videocam_outlined,
  ),
  _SmartItem(
    SmartCollectionKind.screenRecordings,
    'Screen recordings',
    'Recorded clips',
    Icons.fiber_smart_record_outlined,
  ),
  _SmartItem(
    SmartCollectionKind.gifs,
    'GIFs',
    'Animated images',
    Icons.gif_box_outlined,
  ),
  _SmartItem(
    SmartCollectionKind.largeFiles,
    'Large files',
    '25 MB or larger',
    Icons.sd_storage_outlined,
  ),
  _SmartItem(
    SmartCollectionKind.portraits,
    'Portraits',
    'Vertical orientation',
    Icons.crop_portrait_rounded,
  ),
  _SmartItem(
    SmartCollectionKind.landscapes,
    'Landscapes',
    'Wide orientation',
    Icons.crop_landscape_rounded,
  ),
  _SmartItem(
    SmartCollectionKind.duplicates,
    'Duplicate photos',
    'Exact Rust hash matches',
    Icons.control_point_duplicate_rounded,
  ),
  _SmartItem(
    SmartCollectionKind.similar,
    'Similar photos',
    'Near-identical shots',
    Icons.burst_mode_outlined,
  ),
  _SmartItem(
    SmartCollectionKind.blurry,
    'Potentially blurry',
    'Low sharpness score',
    Icons.blur_on_rounded,
  ),
];

class CollectionsScreen extends ConsumerWidget {
  const CollectionsScreen({super.key});

  Future<void> _createCollection(BuildContext context, WidgetRef ref) async {
    final String? name = await showPromptDialog(
      context: context,
      title: 'New collection',
      hint: 'Collection name',
      confirmLabel: 'Create',
    );
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    try {
      final Collection col =
          await ref.read(mediaActionsProvider).createCollection(name);
      if (context.mounted) {
        context.push(
          '/collection',
          extra: UserCollectionArgs(collectionId: col.id, title: col.name),
        );
      }
    } catch (e) {
      if (context.mounted) showLumaSnack(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LumaColors luma = context.lumaColors;
    final List<Collection> collections =
        ref.watch(collectionsProvider).valueOrNull ?? const <Collection>[];
    final Map<String, int> counts =
        ref.watch(collectionCountsProvider).valueOrNull ?? const <String, int>{};
    final Set<String> tags =
        ref.watch(allTagsProvider).valueOrNull ?? const <String>{};

    return PermissionGate(
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: <Widget>[
          SliverAppBar(
            floating: true,
            snap: true,
            backgroundColor: luma.background.withValues(alpha: 0.88),
            title: Text(
              'Collections',
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            actions: <Widget>[
              IconButton(
                tooltip: 'New collection',
                onPressed: () => _createCollection(context, ref),
                icon: const Icon(Icons.add_rounded),
              ),
              IconButton(
                tooltip: 'Settings',
                onPressed: () => context.push('/settings'),
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          const SliverToBoxAdapter(
            child: LumaSectionTitle('Tools & utilities'),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: LumaCard(
                child: Column(
                  children: <Widget>[
                    LumaListRow(
                      title: 'Storage Cleaner',
                      subtitle:
                          'Find duplicates, similar shots, blurry photos & large files',
                      leading: Icon(
                        Icons.cleaning_services_outlined,
                        color: luma.accent,
                      ),
                      onTap: () => context.push('/cleaner'),
                    ),
                    LumaListRow(
                      title: 'Private Vault',
                      subtitle: 'AES-256-GCM encrypted media protected by PIN & biometrics',
                      leading: Icon(
                        Icons.lock_outline_rounded,
                        color: luma.accent,
                      ),
                      onTap: () => context.push('/vault'),
                    ),
                    LumaListRow(
                      title: 'Recently Deleted',
                      subtitle: 'Restore or permanently erase trashed items',
                      divider: false,
                      leading: Icon(
                        Icons.delete_outline_rounded,
                        color: luma.danger,
                      ),
                      onTap: () => context.push('/trash'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: LumaSectionTitle(
              'Your collections',
              trailing: TextButton.icon(
                onPressed: () => _createCollection(context, ref),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('New'),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: collections.isEmpty
                  ? LumaCard(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.collections_bookmark_outlined,
                            color: luma.textSecondary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Create virtual collections to group photos without moving files on disk.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    )
                  : LumaCard(
                      child: Column(
                        children: List<Widget>.generate(
                          collections.length,
                          (int i) {
                            final Collection c = collections[i];
                            final int n = counts[c.id] ?? 0;
                            return LumaListRow(
                              title: c.name,
                              subtitle: '$n item${n == 1 ? '' : 's'}',
                              divider: i < collections.length - 1,
                              leading: const Icon(
                                Icons.collections_bookmark_outlined,
                              ),
                              onTap: () => context.push(
                                '/collection',
                                extra: UserCollectionArgs(
                                  collectionId: c.id,
                                  title: c.name,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
            ),
          ),
          if (tags.isNotEmpty) ...<Widget>[
            const SliverToBoxAdapter(
              child: LumaSectionTitle('Tags'),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: tags.map((String tag) {
                    return GlassPillButton(
                      label: '#$tag',
                      compact: true,
                      onPressed: () => context.push(
                        '/collection',
                        extra: UserCollectionArgs(
                          tag: tag,
                          title: '#$tag',
                        ),
                      ),
                    );
                  }).toList(growable: false),
                ),
              ),
            ),
          ],
          const SliverToBoxAdapter(
            child: LumaSectionTitle('Smart collections'),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 108),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.95,
              ),
              delegate: SliverChildBuilderDelegate(
                (BuildContext context, int i) {
                  final _SmartItem item = _smartItems[i];
                  return GestureDetector(
                    onTap: () => context.push(
                      '/smart',
                      extra: SmartCollectionArgs(
                        kind: item.kind,
                        title: item.title,
                      ),
                    ),
                    child: LumaCard(
                      radius: 20,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: luma.accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              item.icon,
                              size: 20,
                              color: luma.accent,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  item.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                childCount: _smartItems.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

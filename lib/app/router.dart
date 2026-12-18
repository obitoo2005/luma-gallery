import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';

import '../data/settings/settings_repository.dart';
import '../design_system/components/glass_nav_bar.dart';
import '../features/albums/album_detail_screen.dart';
import '../features/albums/albums_screen.dart';
import '../features/cleaner/cleaner_screen.dart';
import '../features/collections/collections_screen.dart';
import '../features/collections/smart_collection_screen.dart';
import '../features/collections/user_collection_screen.dart';
import '../features/editor/editor_screen.dart';
import '../features/photos/photos_screen.dart';
import '../features/search/search_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/trash/trash_screen.dart';
import '../features/vault/vault_screen.dart';
import '../features/video/video_player_screen.dart';
import '../features/viewer/viewer_screen.dart';
import 'route_args.dart';

final Provider<GoRouter> routerProvider = Provider<GoRouter>((Ref ref) {
  final int initialTab = ref.read(initialSettingsProvider).initialTab;
  final String initialLocation = switch (initialTab) {
    1 => '/albums',
    2 => '/search',
    3 => '/collections',
    _ => '/photos',
  };

  return GoRouter(
    initialLocation: initialLocation,
    routes: <RouteBase>[
      StatefulShellRoute.indexedStack(
        builder: (
          BuildContext context,
          GoRouterState state,
          StatefulNavigationShell shell,
        ) {
          return _LumaShell(shell: shell);
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/photos',
                builder: (_, _) => const _PhotosBranchHost(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/albums',
                builder: (_, _) => const AlbumsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/search',
                builder: (_, _) => const SearchScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/collections',
                builder: (_, _) => const CollectionsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/album',
        builder: (_, GoRouterState state) {
          final AlbumDetailArgs args = state.extra! as AlbumDetailArgs;
          return AlbumDetailScreen(args: args);
        },
      ),
      GoRoute(
        path: '/viewer',
        pageBuilder: (_, GoRouterState state) {
          final ViewerRouteArgs args = state.extra! as ViewerRouteArgs;
          return CustomTransitionPage<void>(
            opaque: false,
            barrierColor: Colors.black,
            transitionDuration: const Duration(milliseconds: 240),
            reverseTransitionDuration: const Duration(milliseconds: 200),
            child: ViewerScreen(args: args),
            transitionsBuilder: (_, Animation<double> anim, _, Widget child) {
              return FadeTransition(opacity: anim, child: child);
            },
          );
        },
      ),
      GoRoute(
        path: '/video',
        builder: (_, GoRouterState state) {
          final VideoRouteArgs args = state.extra! as VideoRouteArgs;
          return VideoPlayerScreen(args: args);
        },
      ),
      GoRoute(
        path: '/editor',
        builder: (_, GoRouterState state) {
          final AssetEntity asset = state.extra! as AssetEntity;
          return EditorScreen(asset: asset);
        },
      ),
      GoRoute(
        path: '/smart',
        builder: (_, GoRouterState state) {
          final SmartCollectionArgs args = state.extra! as SmartCollectionArgs;
          return SmartCollectionScreen(args: args);
        },
      ),
      GoRoute(
        path: '/collection',
        builder: (_, GoRouterState state) {
          final UserCollectionArgs args = state.extra! as UserCollectionArgs;
          return UserCollectionScreen(args: args);
        },
      ),
      GoRoute(
        path: '/cleaner',
        builder: (_, _) => const CleanerScreen(),
      ),
      GoRoute(
        path: '/vault',
        builder: (_, _) => const VaultScreen(),
      ),
      GoRoute(
        path: '/trash',
        builder: (_, _) => const TrashScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (_, _) => const SettingsScreen(),
      ),
    ],
  );
});

final StateProvider<bool> shellNavVisibleProvider =
    StateProvider<bool>((Ref ref) => true);

final StateProvider<bool> shellSelectionActiveProvider =
    StateProvider<bool>((Ref ref) => false);

class _PhotosBranchHost extends ConsumerWidget {
  const _PhotosBranchHost();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PhotosScreen(
      onNavVisibilityChanged: (bool v) {
        ref.read(shellNavVisibleProvider.notifier).state = v;
      },
      onSelectionModeChanged: (bool active) {
        ref.read(shellSelectionActiveProvider.notifier).state = active;
      },
    );
  }
}

class _LumaShell extends ConsumerWidget {
  const _LumaShell({required this.shell});
  final StatefulNavigationShell shell;

  static const List<GlassNavDestination> _destinations = <GlassNavDestination>[
    GlassNavDestination(
      label: 'Photos',
      icon: Icons.photo_library_outlined,
      activeIcon: Icons.photo_library_rounded,
    ),
    GlassNavDestination(
      label: 'Albums',
      icon: Icons.folder_copy_outlined,
      activeIcon: Icons.folder_copy_rounded,
    ),
    GlassNavDestination(
      label: 'Search',
      icon: Icons.search_rounded,
      activeIcon: Icons.search_rounded,
    ),
    GlassNavDestination(
      label: 'Collections',
      icon: Icons.auto_awesome_mosaic_outlined,
      activeIcon: Icons.auto_awesome_mosaic_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool navVisible = ref.watch(shellNavVisibleProvider);
    final bool selectionActive = ref.watch(shellSelectionActiveProvider);

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: <Widget>[
          shell,
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Center(
              child: GlassBottomNavBar(
                destinations: _destinations,
                currentIndex: shell.currentIndex,
                visible: !selectionActive &&
                    (shell.currentIndex != 0 || navVisible),
                onSelect: (int index) {
                  ref.read(shellNavVisibleProvider.notifier).state = true;
                  shell.goBranch(
                    index,
                    initialLocation: index == shell.currentIndex,
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

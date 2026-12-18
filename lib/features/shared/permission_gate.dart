import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../design_system/components/glass_controls.dart';
import '../../design_system/theme/luma_colors.dart';
import '../../services/library/library_providers.dart';

/// Wraps top-level library tabs so checking / denied / limited permission
/// states are handled cleanly and consistently without hardcoding fake media.
class PermissionGate extends ConsumerWidget {
  const PermissionGate({
    super.key,
    required this.child,
    this.showLimitedBanner = true,
  });

  final Widget child;
  final bool showLimitedBanner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MediaAccess access = ref.watch(mediaAccessProvider);
    final LumaColors luma = context.lumaColors;

    switch (access) {
      case MediaAccess.checking:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const CircularProgressIndicator(strokeWidth: 2.6),
              const SizedBox(height: 14),
              Text(
                'Preparing your library…',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: luma.textSecondary,
                    ),
              ),
            ],
          ),
        );
      case MediaAccess.denied:
        return SafeArea(
          child: LumaEmptyState(
            icon: Icons.photo_library_outlined,
            title: 'Allow media access',
            message:
                'Luma Gallery needs permission to display your photos and videos. '
                'Everything stays offline on your device.',
            action: Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: <Widget>[
                FilledButton.icon(
                  onPressed: () =>
                      ref.read(mediaAccessProvider.notifier).requestPermission(),
                  icon: const Icon(Icons.lock_open_rounded),
                  label: const Text('Grant access'),
                ),
                OutlinedButton.icon(
                  onPressed: () =>
                      ref.read(mediaAccessProvider.notifier).openSettings(),
                  icon: const Icon(Icons.settings_outlined),
                  label: const Text('Open settings'),
                ),
              ],
            ),
          ),
        );
      case MediaAccess.limited:
        if (!showLimitedBanner) return child;
        return Column(
          children: <Widget>[
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: LumaCard(
                  radius: 16,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: <Widget>[
                      Icon(Icons.shield_outlined, size: 18, color: luma.accent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Limited photo access active',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      TextButton(
                        onPressed: () => ref
                            .read(mediaAccessProvider.notifier)
                            .presentLimitedPicker(),
                        child: const Text('Manage'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(child: child),
          ],
        );
      case MediaAccess.authorized:
        return child;
    }
  }
}

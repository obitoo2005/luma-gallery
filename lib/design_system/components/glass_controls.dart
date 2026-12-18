import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/settings/settings_repository.dart';
import '../glass/liquid_glass.dart';
import '../theme/luma_colors.dart';
import 'luma_haptics.dart';

/// A circular Liquid Glass icon button with a 48dp accessible target.
class GlassIconButton extends ConsumerWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.active = false,
    this.activeColor,
    this.size = 48,
    this.iconSize = 22,
    this.semanticLabel,
    this.foreground,
    this.glass = true,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool active;
  final Color? activeColor;
  final double size;
  final double iconSize;
  final String? semanticLabel;
  final Color? foreground;
  final bool glass;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LumaColors luma = context.lumaColors;
    final Color color = foreground ??
        (active ? (activeColor ?? luma.accent) : luma.textPrimary);
    final double scale = ref.watch(animationScaleProvider).clamp(0.0, 1.25);
    final Widget button = Semantics(
      button: true,
      enabled: onPressed != null,
      label: semanticLabel ?? tooltip,
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed == null
                ? null
                : () {
                    LumaHaptics.selection();
                    onPressed!();
                  },
            customBorder: const CircleBorder(),
            child: Center(
              child: Icon(
                icon,
                size: iconSize,
                color: onPressed == null
                    ? color.withValues(alpha: 0.38)
                    : color,
              ),
            ),
          ),
        ),
      ),
    );

    if (!glass) return button;
    return Tooltip(
      message: tooltip,
      child: AnimatedScale(
        scale: active ? 1.04 : 1.0,
        duration: Duration(milliseconds: (160 * scale).round()),
        curve: Curves.easeOutCubic,
        child: LiquidGlass(
          borderRadius: size / 2,
          interactive: false,
          blur: 16,
          refraction: 0.35,
          thickness: 10,
          shadows: true,
          tint: active
              ? (activeColor ?? luma.accent).withValues(alpha: luma.isDark ? 0.34 : 0.16)
              : luma.glassTint,
          child: button,
        ),
      ),
    );
  }
}

/// A pill-shaped Liquid Glass button with an optional icon and label.
class GlassPillButton extends ConsumerWidget {
  const GlassPillButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.selected = false,
    this.accent,
    this.trailing,
    this.compact = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool selected;
  final Color? accent;
  final Widget? trailing;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LumaColors luma = context.lumaColors;
    final Color activeColor = accent ?? luma.accent;
    final Color fg = selected ? Colors.white : luma.textPrimary;
    return LiquidGlass(
      borderRadius: 999,
      interactive: false,
      blur: 14,
      refraction: 0.25,
      thickness: 9,
      shadows: selected,
      tint: selected ? activeColor.withValues(alpha: 0.86) : luma.glassTint,
      child: Material(
        color: Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed == null
              ? null
              : () {
                  LumaHaptics.selection();
                  onPressed!();
                },
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 12 : 16,
              vertical: compact ? 8 : 11,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: compact ? 16 : 18, color: fg),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: fg,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      ),
                ),
                if (trailing != null) ...<Widget>[
                  const SizedBox(width: 6),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Segmented control with a morphing Liquid Glass selection indicator.
class GlassSegmented<T> extends ConsumerWidget {
  const GlassSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.labelBuilder,
    this.iconBuilder,
  });

  final List<T> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final String Function(T value)? labelBuilder;
  final IconData? Function(T value)? iconBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LumaColors luma = context.lumaColors;
    final double animScale = ref.watch(animationScaleProvider).clamp(0.0, 1.25);
    final int index = segments.indexOf(selected);
    return LiquidGlass(
      borderRadius: 18,
      interactive: false,
      blur: 16,
      refraction: 0.3,
      thickness: 10,
      shadows: false,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: AnimatedAlign(
                alignment: index <= 0
                    ? Alignment.centerLeft
                    : index >= segments.length - 1
                        ? Alignment.centerRight
                        : Alignment(segments.length == 3 && index == 1 ? 0 : 0, 0),
                duration: Duration(milliseconds: (220 * animScale).round()),
                curve: Curves.easeOutBack,
                child: FractionallySizedBox(
                  widthFactor: 1 / segments.length,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: luma.accent.withValues(alpha: luma.isDark ? 0.9 : 0.95),
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: segments.map((T value) {
                final bool isSelected = value == selected;
                final String? label = labelBuilder?.call(value);
                final IconData? icon = iconBuilder?.call(value);
                return Expanded(
                  child: Semantics(
                    button: true,
                    selected: isSelected,
                    label: label,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        LumaHaptics.selection();
                        onChanged(value);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            if (icon != null)
                              Icon(
                                icon,
                                size: 16,
                                color: isSelected ? Colors.white : luma.textSecondary,
                              ),
                            if (icon != null && label != null) const SizedBox(width: 5),
                            if (label != null)
                              Flexible(
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                        color: isSelected
                                            ? Colors.white
                                            : luma.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(growable: false),
            ),
          ],
        ),
      ),
    );
  }
}

/// Glass toggle used where a custom switch makes sense.
class GlassToggle extends StatelessWidget {
  const GlassToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final LumaColors luma = context.lumaColors;
    return Semantics(
      toggled: value,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          LumaHaptics.selection();
          onChanged(!value);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          width: 50,
          height: 30,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: value
                ? luma.accent
                : luma.textSecondary.withValues(alpha: 0.24),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutBack,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens a centered Liquid Glass dialog.
Future<T?> showLumaDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool dismissible = true,
  double maxWidth = 440,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.42),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (BuildContext context, Animation<double> a, Animation<double> b) {
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Builder(builder: builder),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (BuildContext context, Animation<double> animation, Animation<double> secondary, Widget child) {
      final bool reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (reduce) return child;
      final Animation<double> curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// A Liquid Glass dialog surface.
class GlassDialog extends StatelessWidget {
  const GlassDialog({
    super.key,
    required this.title,
    required this.child,
    this.actions = const <Widget>[],
    this.icon,
  });

  final String title;
  final Widget child;
  final List<Widget> actions;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final LumaColors luma = context.lumaColors;
    return LiquidGlass(
      borderRadius: 28,
      padding: const EdgeInsets.all(20),
      interactive: false,
      blur: 26,
      refraction: 0.45,
      thickness: 14,
      child: Material(
        color: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: 22, color: luma.accent),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(title, style: Theme.of(context).textTheme.titleLarge),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(child: child),
            if (actions.isNotEmpty) ...<Widget>[
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: actions,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Confirmation dialog with destructive styling.
Future<bool> showLumaConfirm({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = false,
  IconData? icon,
}) async {
  final bool? result = await showLumaDialog<bool>(
    context: context,
    builder: (BuildContext context) {
      final LumaColors luma = context.lumaColors;
      return GlassDialog(
        title: title,
        icon: icon,
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              cancelLabel,
              style: TextStyle(color: luma.textSecondary),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: destructive ? luma.danger : luma.accent,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel),
          ),
        ],
        child: Text(
          message,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: luma.textSecondary,
              ),
        ),
      );
    },
  );
  return result ?? false;
}

/// Modal bottom sheet with a Liquid Glass surface and drag handle.
Future<T?> showLumaSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.40),
    elevation: 0,
    builder: (BuildContext context) {
      return Padding(
        padding: EdgeInsets.only(
          left: 10,
          right: 10,
          bottom: MediaQuery.viewPaddingOf(context).bottom > 0 ? 8 : 10,
        ),
        child: LiquidGlass(
          borderRadius: 32,
          interactive: false,
          blur: 28,
          refraction: 0.5,
          thickness: 14,
          child: Material(
            color: Colors.transparent,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.86,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const SizedBox(height: 10),
                  Container(
                    width: 38,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: context.lumaColors.textSecondary.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Flexible(child: builder(context)),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// A titled sheet header with optional trailing action.
class SheetHeader extends StatelessWidget {
  const SheetHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final LumaColors luma = context.lumaColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 12, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 20, color: luma.accent),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Empty state with icon, message and optional action.
class LumaEmptyState extends StatelessWidget {
  const LumaEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final LumaColors luma = context.lumaColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: luma.accent.withValues(alpha: 0.12),
              ),
              child: Icon(icon, size: 34, color: luma.accent),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (message != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: luma.textSecondary,
                    ),
              ),
            ],
            if (action != null) ...<Widget>[
              const SizedBox(height: 20),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Error state with retry button.
class LumaErrorState extends StatelessWidget {
  const LumaErrorState({
    super.key,
    required this.message,
    this.onRetry,
    this.title = 'Something went wrong',
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return LumaEmptyState(
      icon: Icons.error_outline_rounded,
      title: title,
      message: message,
      action: onRetry == null
          ? null
          : FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
    );
  }
}

/// Shows a floating glass-styled snackbar message.
void showLumaSnack(BuildContext context, String message, {bool error = false, SnackBarAction? action}) {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Row(
        children: <Widget>[
          Icon(
            error ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
            color: error ? const Color(0xFFFF7A80) : const Color(0xFF5EE08A),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
        ],
      ),
      action: action,
      duration: Duration(milliseconds: error ? 5000 : 3200),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

/// Copies text to the clipboard with a toast. Used for metadata copying.
Future<void> copyWithToast(BuildContext context, String text, {String label = 'Copied'}) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) showLumaSnack(context, label);
}

/// Standard settings / action list row.
class LumaListRow extends StatelessWidget {
  const LumaListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.danger = false,
    this.divider = true,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final LumaColors luma = context.lumaColors;
    final Widget content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: <Widget>[
          if (leading != null) ...<Widget>[
            SizedBox(
              width: 34,
              height: 34,
              child: Center(child: leading),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: danger ? luma.danger : luma.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: 10),
            trailing!,
          ] else if (onTap != null)
            Icon(Icons.chevron_right_rounded, color: luma.textSecondary, size: 22),
        ],
      ),
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                LumaHaptics.selection();
                onTap!();
              },
        child: Column(
          children: <Widget>[
            content,
            if (divider)
              Padding(
                padding: EdgeInsets.only(left: leading != null ? 62 : 16),
                child: Divider(height: 1, color: luma.divider),
              ),
          ],
        ),
      ),
    );
  }
}

/// Soft rounded surface used for grouped rows in sheets and settings.
class LumaCard extends StatelessWidget {
  const LumaCard({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.margin = EdgeInsets.zero,
    this.radius = 20,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final LumaColors luma = context.lumaColors;
    return Padding(
      padding: margin,
      child: Material(
        color: luma.surface,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Section title above grouped content.
class LumaSectionTitle extends StatelessWidget {
  const LumaSectionTitle(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final LumaColors luma = context.lumaColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 16, 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              title.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: luma.textSecondary,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Small colored status chip.
class LumaBadge extends StatelessWidget {
  const LumaBadge({
    super.key,
    required this.label,
    this.color,
    this.icon,
  });

  final String label;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final LumaColors luma = context.lumaColors;
    final Color c = color ?? luma.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 12, color: c),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: c,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

/// Blurred backdrop scrim used under sheets and full-screen overlays.
class LumaScrim extends StatelessWidget {
  const LumaScrim({super.key, this.opacity = 0.45, this.child});

  final double opacity;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      child: ColoredBox(
        color: Colors.black.withValues(alpha: opacity),
        child: child,
      ),
    );
  }
}

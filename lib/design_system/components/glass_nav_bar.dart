import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/settings/settings_repository.dart';
import '../glass/liquid_glass.dart';
import '../theme/luma_colors.dart';
import 'luma_haptics.dart';

@immutable
class GlassNavDestination {
  const GlassNavDestination({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

/// Floating Liquid Glass bottom navigation bar with a morphing pill
/// indicator, spring-based transitions, interactive pointer refraction and
/// scroll-aware visibility.
class GlassBottomNavBar extends ConsumerStatefulWidget {
  const GlassBottomNavBar({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.onSelect,
    this.visible = true,
  });

  final List<GlassNavDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final bool visible;

  @override
  ConsumerState<GlassBottomNavBar> createState() => _GlassBottomNavBarState();
}

class _GlassBottomNavBarState extends ConsumerState<GlassBottomNavBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _indicatorController;
  double _indicatorPos = 0;
  double _fromPos = 0;
  double _toPos = 0;

  @override
  void initState() {
    super.initState();
    _indicatorPos = widget.currentIndex.toDouble();
    _fromPos = _indicatorPos;
    _toPos = _indicatorPos;
    _indicatorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..addListener(() {
        setState(() {
          _indicatorPos = _fromPos +
              (_toPos - _fromPos) * _indicatorController.value;
        });
      });
  }

  @override
  void didUpdateWidget(GlassBottomNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      final bool reduce = ref.read(reducedMotionProvider);
      if (reduce) {
        _indicatorController.stop();
        _indicatorPos = widget.currentIndex.toDouble();
        _fromPos = _indicatorPos;
        _toPos = _indicatorPos;
      } else {
        _fromPos = _indicatorPos;
        _toPos = widget.currentIndex.toDouble();
        const SpringDescription spring = SpringDescription(
          mass: 1.0,
          stiffness: 340.0,
          damping: 26.0,
        );
        _indicatorController.animateWith(SpringSimulation(spring, 0, 1, 0));
      }
    }
  }

  @override
  void dispose() {
    _indicatorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final LumaColors luma = context.lumaColors;
    final bool reduce = ref.watch(reducedMotionProvider);
    final double scale = ref.watch(animationScaleProvider).clamp(0.0, 1.25);
    final double bottomPad = MediaQuery.viewPaddingOf(context).bottom;
    final int count = widget.destinations.length;

    return IgnorePointer(
      ignoring: !widget.visible,
      child: AnimatedSlide(
        offset: widget.visible ? Offset.zero : const Offset(0, 1.35),
        duration: Duration(milliseconds: (240 * scale).round()),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: widget.visible ? 1.0 : 0.0,
          duration: Duration(milliseconds: (180 * scale).round()),
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPad > 0 ? bottomPad + 8 : 14),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: LiquidGlass(
                borderRadius: 32,
                blur: 24,
                thickness: 18,
                refraction: 0.65,
                dispersion: 0.09,
                fresnel: 0.9,
                interactive: true,
                semanticLabel: 'Main navigation bar',
                padding: const EdgeInsets.all(6),
                child: SizedBox(
                  height: 58,
                  child: LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints constraints) {
                      final double itemWidth = constraints.maxWidth / count;
                      final double clampedPos =
                          _indicatorPos.clamp(0.0, (count - 1).toDouble());
                      final double distanceFromRest =
                          (_toPos - _indicatorPos).abs().clamp(0.0, 1.0);
                      final double stretch = reduce ? 0.0 : distanceFromRest * 12.0;

                      return Stack(
                        children: <Widget>[
                          Positioned(
                            left: clampedPos * itemWidth - stretch * 0.5,
                            top: 2,
                            bottom: 2,
                            width: itemWidth + stretch,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(26),
                                color: luma.isDark
                                    ? luma.accent.withValues(alpha: 0.24)
                                    : luma.accent.withValues(alpha: 0.14),
                                border: Border.all(
                                  color: luma.accent.withValues(
                                    alpha: luma.isDark ? 0.42 : 0.28,
                                  ),
                                  width: 1,
                                ),
                              ),
                            ),
                          ),
                          Row(
                            children: List<Widget>.generate(count, (int i) {
                              final GlassNavDestination dest =
                                  widget.destinations[i];
                              final bool selected = i == widget.currentIndex;
                              final Color color = selected
                                  ? luma.accent
                                  : luma.textPrimary.withValues(alpha: 0.78);

                              return Expanded(
                                child: Semantics(
                                  button: true,
                                  selected: selected,
                                  label: dest.label,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(26),
                                    onTap: () {
                                      if (!selected) {
                                        LumaHaptics.selection();
                                      }
                                      widget.onSelect(i);
                                    },
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minWidth: 48,
                                        minHeight: 48,
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: <Widget>[
                                          AnimatedScale(
                                            scale: selected ? 1.08 : 1.0,
                                            duration: Duration(
                                              milliseconds:
                                                  (180 * scale).round(),
                                            ),
                                            curve: Curves.easeOutBack,
                                            child: Icon(
                                              selected
                                                  ? dest.activeIcon
                                                  : dest.icon,
                                              size: 22,
                                              color: color,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            dest.label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall
                                                ?.copyWith(
                                                  color: color,
                                                  fontWeight: selected
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
                                                  fontSize: 11,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

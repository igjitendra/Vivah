import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_semantic_colors.dart';
import 'express_shapes.dart';
import 'express_squish.dart';

/// Runs a pull-to-refresh action with subtle haptic feedback, a minimum visual
/// animation window so reloads never flash abruptly, and a safety timeout so
/// cold/mocked streams never stall the refresh indicator.
Future<void> runVyavahaarRefresh(
  Future<void> Function() action, {
  Duration minDuration = const Duration(milliseconds: 420),
  Duration maxTimeout = const Duration(milliseconds: 900),
}) async {
  HapticFeedback.lightImpact();
  final minDelay = Future<void>.delayed(minDuration);
  try {
    await action().timeout(maxTimeout);
  } catch (_) {
    // Provider errors are surfaced through AsyncValue error UI cleanly.
  }
  await minDelay;
}

/// Pure-Flutter theme-adaptive shimmer effect for skeleton loading states.
/// Stops repeating automatically if animations are disabled in accessibility
/// settings, and disposes cleanly once loaded data replaces the skeleton.
class VyavahaarShimmer extends StatefulWidget {
  final Widget child;
  final Duration period;

  const VyavahaarShimmer({
    super.key,
    required this.child,
    this.period = const Duration(milliseconds: 1350),
  });

  @override
  State<VyavahaarShimmer> createState() => _VyavahaarShimmerState();
}

class _VyavahaarShimmerState extends State<VyavahaarShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final semantic = AppSemanticColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = semantic.cardSubtleBg;
    final highlightColor = Color.lerp(
          semantic.cardSubtleBg,
          semantic.primary,
          isDark ? 0.22 : 0.14,
        ) ??
        semantic.cardBg;

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final slide = (_controller.value * 2.4) - 1.2;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(-1.0 + slide, -0.25),
              end: Alignment(1.0 + slide, 0.25),
              colors: [
                baseColor,
                highlightColor,
                baseColor,
              ],
              stops: const [0.15, 0.5, 0.85],
            ).createShader(bounds);
          },
          child: child,
        );
      },
    );
  }
}

/// Thin animated shimmer progress strip shown briefly at the top of a view
/// while a pull-to-refresh or manual reload is actively running.
class VyavahaarRefreshingStrip extends StatelessWidget {
  final bool visible;

  const VyavahaarRefreshingStrip({
    super.key,
    required this.visible,
  });

  @override
  Widget build(BuildContext context) {
    final semantic = AppSemanticColors.of(context);
    return AnimatedSize(
      duration: Express.fast,
      curve: Express.settle,
      child: visible
          ? SizedBox(
              height: 3,
              width: double.infinity,
              child: VyavahaarShimmer(
                period: const Duration(milliseconds: 950),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: semantic.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const _SkeletonBox({
    this.width,
    required this.height,
    this.radius = 8,
  });

  @override
  Widget build(BuildContext context) {
    final semantic = AppSemanticColors.of(context);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: semantic.cardSubtleBg,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Theme-adaptive organic loading emblem (ExpressBlob + soft rotating ring)
/// replacing plain spinners across detail and export views.
class VyavahaarLoadingIndicator extends StatefulWidget {
  final String? message;
  final double size;

  const VyavahaarLoadingIndicator({
    super.key,
    this.message,
    this.size = 56,
  });

  @override
  State<VyavahaarLoadingIndicator> createState() =>
      _VyavahaarLoadingIndicatorState();
}

class _VyavahaarLoadingIndicatorState extends State<VyavahaarLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final semantic = AppSemanticColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final angle = _controller.value * 2 * math.pi;
                final pulse = 0.94 + 0.06 * math.sin(angle * 2);
                return Transform.scale(
                  scale: pulse,
                  child: SizedBox(
                    width: widget.size,
                    height: widget.size,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        ExpressBlob(
                          size: widget.size,
                          shape: ExpressShape.flower,
                          color: semantic.primary.withValues(alpha: 0.14),
                          spin: angle,
                        ),
                        SizedBox(
                          width: widget.size * 0.52,
                          height: widget.size * 0.52,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.6,
                            strokeCap: StrokeCap.round,
                            color: semantic.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            if (widget.message != null && widget.message!.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                widget.message!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: semantic.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Compact inline skeleton rows used inside Dashboard preview cards.
class VyavahaarSkeletonRows extends StatelessWidget {
  final int count;

  const VyavahaarSkeletonRows({
    super.key,
    this.count = 2,
  });

  @override
  Widget build(BuildContext context) {
    return VyavahaarShimmer(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(count, (i) {
          return Padding(
            padding: EdgeInsets.only(bottom: i == count - 1 ? 0 : 10),
            child: Row(
              children: [
                const _SkeletonBox(width: 34, height: 34, radius: 10),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SkeletonBox(width: 110, height: 11, radius: 6),
                      SizedBox(height: 6),
                      _SkeletonBox(width: 72, height: 9, radius: 5),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const _SkeletonBox(width: 48, height: 16, radius: 8),
              ],
            ),
          );
        }),
      ),
    );
  }
}

/// Full-page animated skeleton card list used while lists or dashboards load.
class VyavahaarSkeletonList extends StatelessWidget {
  final int itemCount;
  final bool showSummaryStrip;
  final EdgeInsetsGeometry padding;

  const VyavahaarSkeletonList({
    super.key,
    this.itemCount = 5,
    this.showSummaryStrip = false,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.md,
      AppSpacing.md,
      AppSpacing.floatingTabBottomPadding + 16,
    ),
  });

  @override
  Widget build(BuildContext context) {
    final semantic = AppSemanticColors.of(context);
    return VyavahaarShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: padding,
        children: [
          if (showSummaryStrip) ...[
            Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: semantic.cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: semantic.cardBorder),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _SkeletonBox(width: 96, height: 13, radius: 6),
                  _SkeletonBox(width: 112, height: 18, radius: 9),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          ...List.generate(itemCount, (index) {
            return Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: semantic.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: semantic.cardBorder),
              ),
              child: Row(
                children: const [
                  _SkeletonBox(width: 44, height: 44, radius: 14),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SkeletonBox(
                          width: 140,
                          height: 13,
                          radius: 6,
                        ),
                        SizedBox(height: 8),
                        _SkeletonBox(
                          width: 100,
                          height: 10,
                          radius: 5,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 12),
                  _SkeletonBox(width: 62, height: 22, radius: 11),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// Smoothly crossfades & gently slides child state transitions (e.g., skeleton
/// -> loaded list, filter switches, or post-refresh reloads).
class VyavahaarReloadSwitcher extends StatelessWidget {
  final Widget child;
  final Duration duration;

  const VyavahaarReloadSwitcher({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 260),
  });

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) return child;

    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: Express.settle,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        final offset = Tween<Offset>(
          begin: const Offset(0, 0.018),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: offset,
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Unified theme-adaptive Pull-to-Refresh wrapper that:
/// - Styling matches the active theme's [AppSemanticColors].
/// - Shows a sleek top shimmer progress strip while refreshing.
/// - Applies a subtle one-shot settle animation on reload completion.
/// - Optionally wraps non-scrollable empty/error views with
///   [AlwaysScrollableScrollPhysics] so pull-to-refresh always works.
class VyavahaarRefreshWrapper extends StatefulWidget {
  final Future<void> Function() onRefresh;
  final Widget child;
  final bool ensureScrollable;
  final double edgeOffset;
  final double displacement;

  const VyavahaarRefreshWrapper({
    super.key,
    required this.onRefresh,
    required this.child,
    this.ensureScrollable = false,
    this.edgeOffset = 0,
    this.displacement = 36,
  });

  @override
  State<VyavahaarRefreshWrapper> createState() =>
      _VyavahaarRefreshWrapperState();
}

class _VyavahaarRefreshWrapperState extends State<VyavahaarRefreshWrapper> {
  bool _isRefreshing = false;
  int _reloadEpoch = 0;

  Future<void> _handleRefresh() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
          _reloadEpoch++;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final semantic = AppSemanticColors.of(context);
    final content = widget.ensureScrollable
        ? LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(child: widget.child),
                ),
              );
            },
          )
        : widget.child;

    final animatedBody = TweenAnimationBuilder<double>(
      key: ValueKey(_reloadEpoch),
      tween: Tween<double>(begin: _reloadEpoch == 0 ? 1.0 : 0.96, end: 1.0),
      duration: Express.quick,
      curve: Express.settle,
      builder: (context, value, child) {
        if (value == 1.0) return child!;
        return Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1.0 - value) * 80),
            child: child,
          ),
        );
      },
      child: content,
    );

    return RefreshIndicator(
      color: semantic.primary,
      backgroundColor: semantic.cardBg,
      strokeWidth: 2.6,
      edgeOffset: widget.edgeOffset,
      displacement: widget.displacement,
      onRefresh: _handleRefresh,
      child: Stack(
        children: [
          animatedBody,
          Positioned(
            top: widget.edgeOffset,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: VyavahaarRefreshingStrip(visible: _isRefreshing),
            ),
          ),
        ],
      ),
    );
  }
}

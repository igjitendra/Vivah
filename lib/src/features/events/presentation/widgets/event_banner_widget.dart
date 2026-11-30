import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../domain/enums/transaction_enums.dart';

/// Displays an Event Card Banner:
/// - Shows user-uploaded cover photo when [bannerImagePath] exists on disk.
/// - Otherwise renders a clean festive gradient banner with the Event Name
///   prominently in large display typography (zero extra/filler text).
class EventBannerWidget extends StatelessWidget {
  final String title;
  final EventType eventType;
  final String? bannerImagePath;
  final double height;
  final BorderRadius borderRadius;
  final Widget? topRightOverlay;

  const EventBannerWidget({
    super.key,
    required this.title,
    required this.eventType,
    this.bannerImagePath,
    this.height = 112,
    this.borderRadius = const BorderRadius.vertical(top: Radius.circular(18)),
    this.topRightOverlay,
  });

  List<Color> _gradientForType(AppSemanticColors semantic) {
    switch (eventType) {
      case EventType.shaadi:
      case EventType.wedding:
      case EventType.sagai:
      case EventType.engagement:
      case EventType.tilak:
      case EventType.baraat:
      case EventType.reception:
        return [
          Color.lerp(semantic.heroStart, semantic.primary, 0.35)!,
          semantic.primary,
        ];
      case EventType.haldi:
      case EventType.mehndi:
      case EventType.festival:
      case EventType.chhathi:
      case EventType.godhBharai:
        return [
          semantic.warning,
          Color.lerp(semantic.warning, semantic.primary, 0.45)!,
        ];
      case EventType.grihaPravesh:
      case EventType.namkaran:
      case EventType.mundan:
      case EventType.janeu:
        return [
          semantic.mila,
          Color.lerp(semantic.mila, semantic.heroEnd, 0.45)!,
        ];
      default:
        return [semantic.heroStart, semantic.heroEnd];
    }
  }

  @override
  Widget build(BuildContext context) {
    final semantic = AppSemanticColors.of(context);
    final hasFile = bannerImagePath != null &&
        bannerImagePath!.trim().isNotEmpty &&
        File(bannerImagePath!).existsSync();
    final colors = _gradientForType(semantic);

    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (hasFile)
              Image.file(
                File(bannerImagePath!),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _TypographicBanner(
                  title: title,
                  colors: colors,
                  onBannerColor: semantic.onVibrant,
                ),
              )
            else
              _TypographicBanner(
                title: title,
                colors: colors,
                onBannerColor: semantic.onVibrant,
              ),

            // Subtle bottom gradient only when image is shown so card transition stays smooth
            if (hasFile)
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.05),
                      Colors.black.withValues(alpha: 0.38),
                    ],
                  ),
                ),
              ),

            if (topRightOverlay != null)
              Positioned(
                top: 8,
                right: 8,
                child: topRightOverlay!,
              ),
          ],
        ),
      ),
    );
  }
}

class _TypographicBanner extends StatelessWidget {
  final String title;
  final List<Color> colors;
  final Color onBannerColor;

  const _TypographicBanner({
    required this.title,
    required this.colors,
    required this.onBannerColor,
  });

  @override
  Widget build(BuildContext context) {
    final displayTitle = title.trim().isNotEmpty ? title.trim() : '•';

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -24,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: onBannerColor.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            left: -18,
            bottom: -26,
            child: Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: onBannerColor.withValues(alpha: 0.06),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: Text(
                displayTitle,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: onBannerColor,
                  letterSpacing: 0.2,
                  height: 1.15,
                  shadows: [
                    Shadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

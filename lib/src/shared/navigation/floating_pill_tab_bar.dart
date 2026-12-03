import 'package:flutter/material.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../widgets/express_squish.dart';

class TabItemData {
  final String label;
  final IconData activeIcon;
  final IconData inactiveIcon;
  final String routePath;

  const TabItemData({
    required this.label,
    required this.activeIcon,
    required this.inactiveIcon,
    required this.routePath,
  });
}

/// Docked theme-adaptive Bottom Navigation Bar with optional centered raised Scan/Quick button
/// modeled cleanly after modern fintech/ledger navigation (left 2 tabs • center circle • right 2 tabs).
class FloatingPillTabBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final List<TabItemData> items;
  final VoidCallback? onCenterAction;
  final VoidCallback? onCenterLongPress;
  final IconData centerIcon;
  final String? centerTooltip;

  const FloatingPillTabBar({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.items,
    this.onCenterAction,
    this.onCenterLongPress,
    this.centerIcon = Icons.qr_code_scanner_rounded,
    this.centerTooltip,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);
    final double bottomInset = MediaQuery.of(context).padding.bottom;
    final double bottomMargin = (bottomInset > 0 ? bottomInset : 8.0) + 4.0;

    final barBg = semantic.cardBg;
    final barBorder = semantic.cardBorder;
    final activeColor = theme.colorScheme.primary;
    final activeFg = theme.colorScheme.onPrimary;
    final inactiveFg = semantic.textSecondary;

    final bool hasSplitCenter = onCenterAction != null && items.length >= 4;
    final int leftCount = hasSplitCenter ? items.length ~/ 2 : items.length;

    Widget buildTabButton(int index) {
      final bool isFocused = index == currentIndex;
      final TabItemData item = items[index];
      final Color iconColor = isFocused ? activeColor : inactiveFg;

      return Expanded(
        child: ExpressSquish(
          scale: 0.92,
          onTap: () => onTabSelected(index),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: isFocused
                        ? activeColor.withValues(alpha: 0.14)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isFocused ? item.activeIcon : item.inactiveIcon,
                    size: 21,
                    color: iconColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: iconColor,
                    fontSize: 10.5,
                    fontWeight: isFocused ? FontWeight.w800 : FontWeight.w600,
                    letterSpacing: 0.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Positioned(
      left: 14,
      right: 14,
      bottom: bottomMargin,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: barBg,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: barBorder, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: semantic.shadow,
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    for (int i = 0; i < leftCount; i++) buildTabButton(i),
                    if (hasSplitCenter) const SizedBox(width: 64),
                    for (int i = leftCount; i < items.length; i++)
                      buildTabButton(i),
                  ],
                ),
              ),
              if (hasSplitCenter)
                Positioned(
                  top: -14,
                  child: Tooltip(
                    message: centerTooltip ?? '',
                    child: ExpressSquish(
                      scale: 0.92,
                      onTap: onCenterAction,
                      child: GestureDetector(
                        onLongPress: onCenterLongPress,
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                activeColor,
                                Color.lerp(activeColor, semantic.heroEnd, 0.25) ??
                                    activeColor,
                              ],
                            ),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: theme.scaffoldBackgroundColor,
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: activeColor.withValues(alpha: 0.42),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Icon(
                            centerIcon,
                            size: 26,
                            color: activeFg,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

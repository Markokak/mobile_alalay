import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../config/app_config.dart';
import '../theme/app_palette.dart';
import '../theme/app_text_styles.dart';
import '../utils/text_width.dart';

class _NavItem {
  const _NavItem(this.icon, this.activeIcon);

  final IconData icon;
  final IconData activeIcon;
}

/// Floating bottom bar with the four tabs: Home, Verify, Transactions and
/// Settings. The selected tab is a blue circle inside the bar; every tab
/// keeps its label, so the selection is never shown by color alone.
class AlalayBottomNav extends StatelessWidget {
  const AlalayBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const _items = [
    _NavItem(Icons.home_outlined, Icons.home),
    _NavItem(Icons.qr_code_scanner, Icons.qr_code_scanner),
    _NavItem(Icons.receipt_long_outlined, Icons.receipt_long),
    _NavItem(Icons.settings_outlined, Icons.settings),
  ];

  /// Tab widths and one text size for all labels. The tabs are equally wide
  /// while every label fits; otherwise a longer label gets a wider tab.
  /// Labels shrink only when all of them together do not fit, and then all
  /// by the same amount.
  static ({List<double> tabs, double textScale}) _fit(
    BuildContext context,
    List<String> labels,
    double width,
  ) {
    const gap = 8.0;
    final size = AppTextStyles.label.fontSize!;
    final wanted = MediaQuery.textScalerOf(context).scale(size) / size;
    // Measured in bold, so a tab does not change when it is selected.
    final widths = [
      for (final label in labels)
        textWidth(
          context,
          label,
          AppTextStyles.label.copyWith(fontWeight: FontWeight.w700),
          scaler: TextScaler.noScaling,
        ),
    ];
    final equal = width / labels.length;
    if (widths.reduce(math.max) * wanted + gap <= equal) {
      return (tabs: List.filled(labels.length, equal), textScale: wanted);
    }
    final room = width - gap * labels.length;
    final total = widths.reduce((a, b) => a + b);
    final textScale = math.min(wanted, room / total);
    final extra = (room - total * textScale) / labels.length;
    return (
      tabs: [for (final w in widths) w * textScale + gap + extra],
      textScale: textScale,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final labels = [
      l10n.navHome,
      l10n.navVerify,
      l10n.navTransactions,
      l10n.navSettings,
    ];

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      // Four labels must fit side by side, so they grow only up to a point.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: AppConfig.maxNavLabelTextScale,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: palette.border.withValues(alpha: 0.35),
              width: palette.borderWidth,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1F0E1A33),
                blurRadius: 16,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final fit = _fit(context, labels, constraints.maxWidth);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < _items.length; i++)
                      SizedBox(
                        width: fit.tabs[i],
                        child: _NavButton(
                          item: _items[i],
                          label: labels[i],
                          textScale: fit.textScale,
                          active: i == currentIndex,
                          onTap: () => onTap(i),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.label,
    required this.textScale,
    required this.active,
    required this.onTap,
  });

  final _NavItem item;
  final String label;
  final double textScale;
  final bool active;
  final VoidCallback onTap;

  static const double _circle = 48;
  static const double _iconSize = 26;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: _circle,
                height: _circle,
                decoration: BoxDecoration(
                  color: active ? palette.primary : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  active ? item.activeIcon : item.icon,
                  size: _iconSize,
                  color: active ? palette.onPrimary : palette.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                textAlign: TextAlign.center,
                textScaler: TextScaler.linear(textScale),
                style: AppTextStyles.label.copyWith(
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? palette.primary : palette.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
            ],
          ),
        ),
      ),
    );
  }
}

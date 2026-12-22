import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Gradient app bar with rounded bottom corners and the white ALALAY logo.
/// [trailing] sits on the right (e.g. a refresh button).
class AlalayHeader extends StatelessWidget {
  const AlalayHeader({super.key, this.trailing});

  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return Container(
      padding: EdgeInsets.fromLTRB(16, topInset + 8, 12, 8),
      constraints: BoxConstraints(minHeight: topInset + AppDimens.headerHeight),
      decoration: const BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      child: Row(children: [const AlalayLogo(), const Spacer(), ?trailing]),
    );
  }
}

/// White ALALAY wordmark with its mark.
class AlalayLogo extends StatelessWidget {
  const AlalayLogo({super.key, this.size = 24, this.color = Colors.white});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'ALALAY',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.volunteer_activism, color: color, size: size + 4),
          const SizedBox(width: 8),
          Text(
            'ALALAY',
            style: AppTextStyles.title.copyWith(
              color: color,
              fontSize: size * 0.9,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

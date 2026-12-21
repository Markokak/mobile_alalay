import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Bordered white card with an optional uppercase heading.
class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    required this.child,
    this.heading,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.background,
  });

  final Widget child;
  final String? heading;
  final EdgeInsets padding;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (heading != null) ...[
            Semantics(
              header: true,
              child: Text(heading!.toUpperCase(), style: AppTextStyles.label),
            ),
            const SizedBox(height: 10),
          ],
          child,
        ],
      ),
    );
  }
}

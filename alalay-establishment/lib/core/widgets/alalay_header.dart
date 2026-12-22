import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import 'alalay_logo.dart';

/// Gradient top bar with rounded bottom corners and the white logo, as in
/// the Beneficiary App. [trailing] sits on the right.
class AlalayHeader extends StatelessWidget {
  const AlalayHeader({super.key, this.trailing});

  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final topInset = MediaQuery.paddingOf(context).top;
    return Container(
      padding: EdgeInsets.fromLTRB(20, topInset + 12, 12, 14),
      decoration: BoxDecoration(
        gradient: palette.headerGradient,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
      ),
      child: Row(
        children: [
          const AlalayHeaderLogo(),
          const Spacer(),
          if (trailing != null)
            // Buttons on the gradient are white.
            IconButtonTheme(
              data: IconButtonThemeData(
                style: IconButton.styleFrom(
                  foregroundColor: Colors.white,
                  minimumSize: const Size(
                    AppDimens.minTapTarget,
                    AppDimens.minTapTarget,
                  ),
                ),
              ),
              child: trailing!,
            ),
        ],
      ),
    );
  }
}

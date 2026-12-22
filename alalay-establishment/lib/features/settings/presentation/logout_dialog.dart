import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../l10n/l10n.dart';

/// The log out dialog of design 19: a blue title, an outlined Cancel and a
/// red Log out. Resolves to true when the cashier confirms. The buttons
/// stack at large text so neither label is cut off.
Future<bool> showLogoutDialog(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) {
      final l10n = context.l10n;
      final palette = context.palette;
      final cancel = OutlinedAppButton(
        label: l10n.cancel,
        onPressed: () => Navigator.of(context).pop(false),
      );
      final logout = PrimaryButton(
        label: l10n.logoutButton,
        color: palette.error,
        onPressed: () => Navigator.of(context).pop(true),
      );
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        ),
        backgroundColor: palette.card,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.logoutTitle,
                  style: AppTextStyles.headline.copyWith(
                    color: palette.primary,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.logoutBody,
                style: AppTextStyles.body.copyWith(color: palette.text),
              ),
              const SizedBox(height: 20),
              if (useStackedRows(context)) ...[
                logout,
                const SizedBox(height: 12),
                cancel,
              ] else
                Row(
                  children: [
                    Expanded(child: cancel),
                    const SizedBox(width: 12),
                    Expanded(child: logout),
                  ],
                ),
            ],
          ),
        ),
      );
    },
  );
  return ok ?? false;
}

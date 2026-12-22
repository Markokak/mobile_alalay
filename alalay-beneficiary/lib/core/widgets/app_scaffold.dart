import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'alalay_header.dart';

/// Page layout used by every tab screen: [AlalayHeader], an optional title row
/// with a back button, and the body.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.title,
    this.onBack,
    this.scrollable = true,
    this.bottom,
    this.headerTrailing,
  });

  final Widget body;
  final String? title;

  /// When set, a back button is shown before [title].
  final VoidCallback? onBack;

  /// Wraps [body] in a scroll view with page padding.
  final bool scrollable;

  /// Fixed area under the body (action buttons).
  final Widget? bottom;

  /// Shown on the right of the header.
  final Widget? headerTrailing;

  @override
  Widget build(BuildContext context) {
    final titleRow = title == null
        ? null
        : Padding(
            padding: EdgeInsets.fromLTRB(
              onBack == null ? AppDimens.pagePadding : 4,
              12,
              AppDimens.pagePadding,
              4,
            ),
            child: Row(
              children: [
                if (onBack != null)
                  IconButton(
                    onPressed: onBack,
                    tooltip: 'Back',
                    icon: const Icon(Icons.arrow_back, color: AppColors.text),
                  ),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(title!, style: AppTextStyles.title),
                  ),
                ),
              ],
            ),
          );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AlalayHeader(trailing: headerTrailing),
          ?titleRow,
          Expanded(
            child: scrollable
                ? SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimens.pagePadding,
                      12,
                      AppDimens.pagePadding,
                      24,
                    ),
                    child: body,
                  )
                : body,
          ),
          if (bottom != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.pagePadding,
                8,
                AppDimens.pagePadding,
                12,
              ),
              child: bottom,
            ),
        ],
      ),
    );
  }
}

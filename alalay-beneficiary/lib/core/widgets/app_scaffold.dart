import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_text_styles.dart';
import 'alalay_header.dart';
import 'whole_word_text.dart';

/// Page layout for every signed-in screen: the [AlalayHeader], an optional
/// title row with a back button, and the body.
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

  /// Fixed area under the body.
  final Widget? bottom;

  /// Shown on the right of the header.
  final Widget? headerTrailing;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasTitleRow = title != null || onBack != null;

    return Scaffold(
      backgroundColor: palette.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AlalayHeader(trailing: headerTrailing),
          if (hasTitleRow)
            Padding(
              padding: EdgeInsets.fromLTRB(
                onBack == null ? AppDimens.pagePadding : 6,
                12,
                AppDimens.pagePadding,
                0,
              ),
              child: Row(
                children: [
                  if (onBack != null)
                    IconButton(
                      onPressed: onBack,
                      tooltip: context.l10n.back,
                      icon: Icon(Icons.arrow_back, color: palette.text),
                    ),
                  if (title != null)
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: WholeWordText(
                          title!,
                          style: AppTextStyles.headline.copyWith(
                            color: palette.primary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: scrollable
                ? SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimens.pagePadding,
                      16,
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

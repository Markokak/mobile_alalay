import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_text_styles.dart';
import 'alalay_header.dart';
import 'whole_word_text.dart';

/// Page layout for every signed-in screen: the [AlalayHeader], an optional
/// title row with a round back button, and the body.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.title,
    this.onBack,
    this.scrollable = true,
    this.bottom,
    this.headerTrailing,
    this.header = true,
  });

  final Widget body;
  final String? title;

  /// When set, a back button is shown before [title].
  final VoidCallback? onBack;

  /// Wraps [body] in a scroll view with page padding.
  final bool scrollable;

  /// Fixed area under the body (the main button of a step).
  final Widget? bottom;

  /// Shown on the right of the header.
  final Widget? headerTrailing;

  /// False leaves out the gradient header (screens pushed above the tabs
  /// keep it; full-screen camera views do not).
  final bool header;

  /// From this text size up, [bottom] scrolls with the page instead of
  /// staying fixed, so the buttons do not squeeze the content.
  static const double _scrollBottomFromTextScale = 1.5;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasTitleRow = title != null || onBack != null;
    final bottomScrolls =
        scrollable &&
        bottom != null &&
        MediaQuery.textScalerOf(context).scale(16) >=
            16 * _scrollBottomFromTextScale;

    return Scaffold(
      backgroundColor: palette.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header)
            AlalayHeader(trailing: headerTrailing)
          else
            SizedBox(height: MediaQuery.paddingOf(context).top),
          if (hasTitleRow)
            Padding(
              padding: EdgeInsets.fromLTRB(
                onBack == null ? AppDimens.pagePadding : 12,
                12,
                AppDimens.pagePadding,
                0,
              ),
              child: Row(
                children: [
                  if (onBack != null) ...[
                    CircleBackButton(onPressed: onBack!),
                    const SizedBox(width: 8),
                  ],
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
                    padding: EdgeInsets.fromLTRB(
                      AppDimens.pagePadding,
                      16,
                      AppDimens.pagePadding,
                      24 +
                          (bottomScrolls
                              ? MediaQuery.paddingOf(context).bottom
                              : 0),
                    ),
                    child: bottomScrolls
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              body,
                              const SizedBox(height: 24),
                              bottom!,
                            ],
                          )
                        : body,
                  )
                : body,
          ),
          if (bottom != null && !bottomScrolls)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimens.pagePadding,
                  8,
                  AppDimens.pagePadding,
                  12,
                ),
                child: bottom,
              ),
            ),
        ],
      ),
    );
  }
}

/// The round back button of the design: a white circle with a border and a
/// blue arrow, 48 by 48.
class CircleBackButton extends StatelessWidget {
  const CircleBackButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return IconButton(
      onPressed: onPressed,
      tooltip: context.l10n.back,
      style: IconButton.styleFrom(
        backgroundColor: palette.card,
        foregroundColor: palette.primary,
        minimumSize: const Size(AppDimens.minTapTarget, AppDimens.minTapTarget),
        shape: CircleBorder(side: palette.borderSide),
      ),
      icon: const Icon(Icons.arrow_back),
    );
  }
}

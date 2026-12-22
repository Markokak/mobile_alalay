import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../network/api_exception.dart';
import '../theme/app_palette.dart';
import '../theme/app_text_styles.dart';
import '../utils/manila_time.dart';
import 'key_value_row.dart';
import 'outlined_app_button.dart';
import 'status_banner.dart';

/// Loading, empty, error and offline states share this layout, so they look
/// the same on every screen: an icon in a tinted circle, a title, a message
/// and an optional action.
class StateMessage extends StatelessWidget {
  const StateMessage({
    super.key,
    required this.title,
    this.icon,
    this.leading,
    this.message,
    this.action,
  });

  final IconData? icon;

  /// Drawn instead of [icon] (the loading spinner).
  final Widget? leading;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: palette.tint,
              shape: BoxShape.circle,
            ),
            child:
                leading ??
                Icon(
                  icon ?? Icons.info_outline,
                  size: 36,
                  color: palette.primary,
                ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: AppTextStyles.subtitle.copyWith(color: palette.text),
            textAlign: TextAlign.center,
          ),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              message!,
              style: AppTextStyles.body.copyWith(color: palette.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}

/// Centers a message in its place. When it is taller than that place (at a
/// large text size) it scrolls, so its text and button can be reached.
class CenteredMessage extends StatelessWidget {
  const CenteredMessage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => constraints.hasBoundedHeight
        ? SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(child: child),
            ),
          )
        : Center(child: child),
  );
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label});

  /// Defaults to "Loading".
  final String? label;

  @override
  Widget build(BuildContext context) {
    final text = label ?? context.l10n.loading;
    return CenteredMessage(
      child: Semantics(
        label: text,
        liveRegion: true,
        excludeSemantics: true,
        child: StateMessage(
          title: text,
          leading: const SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
        ),
      ),
    );
  }
}

/// Empty lists and screens opened without their data.
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => CenteredMessage(
    child: StateMessage(
      icon: icon,
      title: title,
      message: message,
      action: action,
    ),
  );
}

/// Full error state with a retry button. Connection problems get the
/// offline wording.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final offline =
        error is ApiException && (error as ApiException).isConnectivity;
    return CenteredMessage(
      child: StateMessage(
        icon: offline ? Icons.wifi_off : Icons.error_outline,
        title: offline ? l10n.errorOfflineTitle : l10n.errorTitle,
        message: l10n.apiError(error),
        action: SizedBox(
          width: useStackedRows(context) ? double.infinity : 240,
          child: OutlinedAppButton(
            label: l10n.tryAgain,
            icon: Icons.refresh,
            onPressed: onRetry,
          ),
        ),
      ),
    );
  }
}

/// A part of a screen that failed to load, with a small retry button.
class SectionError extends StatelessWidget {
  const SectionError({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Icon(Icons.error_outline, color: palette.error, size: 24),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  message,
                  style: AppTextStyles.body.copyWith(color: palette.text),
                ),
              ),
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(context.l10n.tryAgain),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Shown above saved content when the latest refresh failed.
class StaleBanner extends StatelessWidget {
  const StaleBanner({super.key, required this.error, required this.savedAt});

  final Object error;
  final DateTime? savedAt;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final offline =
        error is ApiException && (error as ApiException).isConnectivity;
    final at = savedAt;
    return StatusBanner(
      tone: BannerTone.warning,
      icon: offline ? Icons.wifi_off : Icons.sync_problem,
      title: offline ? l10n.staleOfflineTitle : l10n.staleErrorTitle,
      message: at == null
          ? l10n.staleSaved
          : l10n.staleSavedOn(ManilaTime.dateTime(at)),
    );
  }
}

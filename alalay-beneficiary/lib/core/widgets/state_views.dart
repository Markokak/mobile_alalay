import 'package:flutter/material.dart';

import '../network/api_exception.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/manila_time.dart';
import 'outlined_app_button.dart';
import 'status_banner.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label = 'Loading'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Semantics(
          label: label,
          child: const CircularProgressIndicator(),
        ),
      ),
    );
  }
}

/// Centred icon, title and message for empty lists.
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
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: AppColors.inactiveIcon),
          const SizedBox(height: 12),
          Text(
            title,
            style: AppTextStyles.subtitle,
            textAlign: TextAlign.center,
          ),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              message!,
              style: AppTextStyles.muted,
              textAlign: TextAlign.center,
            ),
          ],
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

/// Full error state with a retry button. Connection problems get the
/// offline wording.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final api = error is ApiException ? error as ApiException : null;
    final offline = api?.isConnectivity ?? false;
    return EmptyView(
      icon: offline ? Icons.wifi_off : Icons.error_outline,
      title: offline ? 'You are offline' : 'Something went wrong',
      message: api?.userMessage ?? 'Try again in a moment.',
      action: SizedBox(
        width: 200,
        child: OutlinedAppButton(
          label: 'Try again',
          icon: Icons.refresh,
          onPressed: onRetry,
        ),
      ),
    );
  }
}

/// Shown above cached content when the latest refresh failed.
class StaleBanner extends StatelessWidget {
  const StaleBanner({super.key, required this.error, required this.savedAt});

  final ApiException error;
  final DateTime savedAt;

  @override
  Widget build(BuildContext context) {
    final offline = error.isConnectivity;
    return StatusBanner(
      tone: BannerTone.warning,
      icon: offline ? Icons.wifi_off : Icons.sync_problem,
      title: offline ? 'Offline' : 'Could not refresh',
      message: 'Showing what was saved on ${ManilaTime.dateTime(savedAt)}.',
    );
  }
}

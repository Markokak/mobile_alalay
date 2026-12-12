import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/cashier/data/cashier_list_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Gradient app bar with rounded bottom corners, the white ALALAY logo and
/// the on-duty cashier chip.
class AlalayHeader extends ConsumerWidget {
  const AlalayHeader({super.key, this.showCashierChip = true});

  final bool showCashierChip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cashier = ref.watch(currentCashierProvider);
    final topInset = MediaQuery.paddingOf(context).top;

    return Container(
      padding: EdgeInsets.fromLTRB(16, topInset + 8, 12, 8),
      constraints: BoxConstraints(minHeight: topInset + AppDimens.headerHeight),
      decoration: const BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      child: Row(
        children: [
          const AlalayLogo(),
          const Spacer(),
          if (showCashierChip && cashier != null)
            Flexible(
              child: Semantics(
                button: true,
                label: 'Cashier on duty: ${cashier.name}. Tap to switch.',
                excludeSemantics: true,
                child: Material(
                  color: Colors.white.withValues(alpha: 0.18),
                  shape: const StadiumBorder(
                    side: BorderSide(color: Colors.white54),
                  ),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => context.push('/select-cashier'),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppDimens.minTapTarget,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.person_outline,
                              size: 18,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Cashier: ${cashier.name}',
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.badge.copyWith(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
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

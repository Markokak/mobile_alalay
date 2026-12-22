import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/cashier/data/cashier_list_repository.dart';
import '../../features/cashier/data/establishment_repository.dart';
import '../../features/cashier/presentation/edit_cashier_list_screen.dart';
import '../../features/cashier/presentation/select_cashier_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/receipt/presentation/capture_receipt_screen.dart';
import '../../features/receipt/presentation/check_receipt_screen.dart';
import '../../features/receipt/presentation/receipt_preview_screen.dart';
import '../../features/receipt/presentation/saved_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/transactions/presentation/digital_receipt_screen.dart';
import '../../features/transactions/presentation/history_screen.dart';
import '../../features/transactions/presentation/transaction_details_screen.dart';
import '../../features/verify/presentation/verification_flow.dart';
import '../../features/verify/presentation/verification_result_screen.dart';
import '../../features/verify/presentation/verify_screen.dart';
import '../widgets/alalay_bottom_nav.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Paths of the verify steps, in order.
abstract final class VerifyRoutes {
  static const root = '/verify';
  static const result = '/verify/result';
  static const capture = '/verify/receipt';
  static const preview = '/verify/receipt/preview';
  static const check = '/verify/receipt/check';
  static const saved = '/verify/saved';
}

/// Where a transaction's details and receipt photo open: under Home (so the
/// Home tab stays selected) or under Transactions.
abstract final class TransactionRoutes {
  static String details(String reference, {bool fromHome = false}) =>
      '${fromHome ? '/home/transaction' : '/transactions'}/'
      '${Uri.encodeComponent(reference)}';

  static String receipt(String reference, {bool fromHome = false}) =>
      '${details(reference, fromHome: fromHome)}/receipt';
}

final routerProvider = Provider<GoRouter>((ref) {
  // Re-run redirects when the store signs in or out, or the cashier on duty
  // is set or cleared: the redirects only check for null. Not when one
  // cashier changes to another, because that refresh would put back the
  // page that "Change cashier" just closed.
  final refresh = ValueNotifier<int>(0);
  void onSetOrCleared(Object? previous, Object? next) {
    if ((previous == null) != (next == null)) refresh.value++;
  }

  ref
    ..listen(authSessionProvider, (prev, next) => onSetOrCleared(prev, next))
    ..listen(
      currentCashierProvider,
      (prev, next) => onSetOrCleared(prev, next),
    );

  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    refreshListenable: refresh,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final session = ref.read(authSessionProvider);
      final cashier = ref.read(currentCashierProvider);

      // Sign-in is two steps: the store account, then the cashier on duty.
      if (session == null) return loc == '/login' ? null : '/login';
      if (loc == '/login') return cashier == null ? '/select-cashier' : '/home';
      if (cashier == null && loc != '/select-cashier') return '/select-cashier';

      // The cashier list opens only after the store PIN.
      if (loc == '/settings/cashiers') {
        final unlock = ref.read(pinUnlockProvider);
        if (unlock == null || !unlock.isActive) return '/settings';
      }

      // Each verify step needs the previous step's data in memory.
      final flow = ref.read(verificationFlowProvider);
      return switch (loc) {
        VerifyRoutes.result when flow.result == null => VerifyRoutes.root,
        VerifyRoutes.capture when flow.valid == null => VerifyRoutes.root,
        VerifyRoutes.preview when flow.valid == null => VerifyRoutes.root,
        VerifyRoutes.preview when flow.photoPath == null =>
          VerifyRoutes.capture,
        VerifyRoutes.check when flow.valid == null || !flow.readyToCheck =>
          VerifyRoutes.root,
        VerifyRoutes.saved when flow.saved == null => VerifyRoutes.root,
        _ => null,
      };
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: '/select-cashier',
        builder: (_, _) => const SelectCashierScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const HomeScreen(),
                routes: [
                  GoRoute(
                    path: 'transaction/:ref',
                    builder: (_, state) => TransactionDetailsScreen(
                      reference: state.pathParameters['ref']!,
                      fromHome: true,
                    ),
                    routes: [
                      GoRoute(
                        path: 'receipt',
                        builder: (_, state) => DigitalReceiptScreen(
                          reference: state.pathParameters['ref']!,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: VerifyRoutes.root,
                builder: (_, _) => const VerifyScreen(),
                routes: [
                  GoRoute(
                    path: 'result',
                    builder: (_, _) => const VerificationResultScreen(),
                  ),
                  GoRoute(
                    path: 'receipt',
                    builder: (_, _) => const CaptureReceiptScreen(),
                    routes: [
                      GoRoute(
                        path: 'preview',
                        builder: (_, _) => const ReceiptPreviewScreen(),
                      ),
                      GoRoute(
                        path: 'check',
                        builder: (_, _) => const CheckReceiptScreen(),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'saved',
                    builder: (_, _) => const SavedScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/transactions',
                builder: (_, _) => const HistoryScreen(),
                routes: [
                  GoRoute(
                    path: ':ref',
                    builder: (_, state) => TransactionDetailsScreen(
                      reference: state.pathParameters['ref']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'receipt',
                        builder: (_, state) => DigitalReceiptScreen(
                          reference: state.pathParameters['ref']!,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (_, _) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: 'cashiers',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (_, _) => const EditCashierListScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

class _AppShell extends StatelessWidget {
  const _AppShell({required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: AlalayBottomNav(
        currentIndex: shell.currentIndex,
        // Tapping the active tab returns to its first screen.
        onTap: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
      ),
    );
  }
}

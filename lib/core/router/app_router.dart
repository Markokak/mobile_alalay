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
import '../../features/receipt/presentation/confirm_receipt_screen.dart';
import '../../features/receipt/presentation/saved_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/transactions/presentation/history_screen.dart';
import '../../features/transactions/presentation/transaction_details_screen.dart';
import '../../features/verify/presentation/verification_flow.dart';
import '../../features/verify/presentation/verification_result_screen.dart';
import '../../features/verify/presentation/verify_screen.dart';
import '../config/app_config.dart';
import '../widgets/alalay_bottom_nav.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final routerProvider = Provider<GoRouter>((ref) {
  // Re-run redirects when the session or the on-duty cashier changes.
  final refresh = ValueNotifier<int>(0);
  ref
    ..listen(authSessionProvider, (_, _) => refresh.value++)
    ..listen(currentCashierProvider, (_, _) => refresh.value++);

  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    refreshListenable: refresh,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final session = ref.read(authSessionProvider);
      final cashier = ref.read(currentCashierProvider);

      if (session == null) return loc == '/login' ? null : '/login';
      if (loc == '/login') return cashier == null ? '/select-cashier' : '/home';
      if (cashier == null && loc != '/select-cashier') return '/select-cashier';

      if (loc == '/settings/cashiers') {
        final unlockedAt = ref.read(pinUnlockProvider);
        final unlocked =
            unlockedAt != null &&
            DateTime.now().difference(unlockedAt) < AppConfig.pinUnlockWindow;
        if (!unlocked) return '/settings';
      }

      // Each verify step needs the previous step's data in memory.
      final flow = ref.read(verificationFlowProvider);
      return switch (loc) {
        '/verify/result' when flow.result == null => '/verify',
        '/verify/receipt' when flow.valid == null => '/verify',
        '/verify/receipt/confirm' when flow.ocr == null => '/verify',
        '/verify/saved' when flow.saved == null => '/verify',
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
              GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/verify',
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
                        path: 'confirm',
                        builder: (_, _) => const ConfirmReceiptScreen(),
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

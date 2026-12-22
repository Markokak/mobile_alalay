import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/account/presentation/account_screen.dart';
import '../../features/announcements/domain/announcement.dart';
import '../../features/announcements/presentation/announcement_details_screen.dart';
import '../../features/announcements/presentation/announcements_screen.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/presentation/claim_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/privacy_notice_screen.dart';
import '../../features/profile/presentation/home_screen.dart';
import '../../features/profile/presentation/qr_fullscreen_screen.dart';
import '../../features/transactions/domain/beneficiary_transaction.dart';
import '../../features/transactions/presentation/history_screen.dart';
import '../../features/transactions/presentation/transaction_details_screen.dart';
import '../widgets/alalay_bottom_nav.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Screens reachable without a session.
const _publicPaths = {'/login', '/claim', '/privacy'};

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authSessionProvider, (_, _) => refresh.value++);

  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    refreshListenable: refresh,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final signedIn = ref.read(authSessionProvider) != null;
      if (!signedIn) return _publicPaths.contains(loc) ? null : '/login';
      if (loc == '/login' || loc == '/claim') return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/claim', builder: (_, _) => const ClaimScreen()),
      GoRoute(
        path: '/privacy',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const PrivacyNoticeScreen(),
      ),
      GoRoute(
        path: '/qr',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const QrFullscreenScreen(),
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
                path: '/history',
                builder: (_, _) => const HistoryScreen(),
                routes: [
                  GoRoute(
                    path: 'details',
                    builder: (_, state) => TransactionDetailsScreen(
                      transaction: state.extra is BeneficiaryTransaction
                          ? state.extra! as BeneficiaryTransaction
                          : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/news',
                builder: (_, _) => const AnnouncementsScreen(),
                routes: [
                  GoRoute(
                    path: 'details',
                    builder: (_, state) => AnnouncementDetailsScreen(
                      announcement: state.extra is Announcement
                          ? state.extra! as Announcement
                          : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/account',
                builder: (_, _) => const AccountScreen(),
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

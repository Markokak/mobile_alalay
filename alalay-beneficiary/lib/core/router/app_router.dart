import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/announcements/domain/announcement.dart';
import '../../features/announcements/presentation/announcement_details_screen.dart';
import '../../features/announcements/presentation/announcements_screen.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/presentation/claim_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/privacy_notice_screen.dart';
import '../../features/establishments/presentation/stores_screen.dart';
import '../../features/profile/presentation/home_screen.dart';
import '../../features/profile/presentation/my_card_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/profile/presentation/qr_fullscreen_screen.dart';
import '../../features/settings/presentation/about_screen.dart';
import '../../features/settings/presentation/help_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/transactions/domain/beneficiary_transaction.dart';
import '../../features/transactions/presentation/digital_receipt_screen.dart';
import '../../features/transactions/presentation/history_screen.dart';
import '../../features/transactions/presentation/transaction_details_screen.dart';
import '../theme/app_palette.dart';
import '../widgets/alalay_bottom_nav.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Screens reachable without a session.
const _publicPaths = {'/login', '/claim', '/privacy'};

BeneficiaryTransaction? _transaction(GoRouterState state) =>
    state.extra is BeneficiaryTransaction
    ? state.extra! as BeneficiaryTransaction
    : null;

Announcement? _announcement(GoRouterState state) =>
    state.extra is Announcement ? state.extra! as Announcement : null;

/// Four tabs: Home, My Card, History and Profile. Screens opened from a tab
/// stay inside it, under the bottom bar; the privacy notice and the
/// full-screen QR cover the whole screen.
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
              GoRoute(
                path: '/home',
                builder: (_, _) => const HomeScreen(),
                routes: [
                  GoRoute(
                    path: 'announcements',
                    builder: (_, _) => const AnnouncementsScreen(),
                    routes: [
                      GoRoute(
                        path: 'details',
                        builder: (_, state) => AnnouncementDetailsScreen(
                          announcement: _announcement(state),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'stores',
                    builder: (_, _) => const StoresScreen(),
                  ),
                  GoRoute(
                    path: 'transaction',
                    builder: (_, state) => TransactionDetailsScreen(
                      transaction: _transaction(state),
                      origin: DetailsOrigin.home,
                    ),
                    routes: [
                      GoRoute(
                        path: 'receipt',
                        builder: (_, state) => DigitalReceiptScreen(
                          transaction: _transaction(state),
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
              GoRoute(path: '/card', builder: (_, _) => const MyCardScreen()),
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
                      transaction: _transaction(state),
                      origin: DetailsOrigin.history,
                    ),
                    routes: [
                      GoRoute(
                        path: 'receipt',
                        builder: (_, state) => DigitalReceiptScreen(
                          transaction: _transaction(state),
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
                path: '/profile',
                builder: (_, _) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'settings',
                    builder: (_, _) => const SettingsScreen(),
                    routes: [
                      GoRoute(
                        path: 'help',
                        builder: (_, _) => const HelpScreen(),
                      ),
                      GoRoute(
                        path: 'about',
                        builder: (_, _) => const AboutScreen(),
                      ),
                    ],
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
      backgroundColor: context.palette.background,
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

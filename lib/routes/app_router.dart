import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/session_store.dart';
import '../features/asset_management/application/asset_list_notifier.dart';
import '../features/project_management/application/project_list_notifier.dart';
import '../features/monitoring/application/monitoring_notifier.dart';
import '../features/monitoring/application/follow_up.dart';
import '../features/monitoring/application/catalog.dart';

import '../screens/alerts_screen.dart';
import '../screens/follow_ups_screen.dart';
import '../screens/application_catalog_screen.dart';
import '../features/asset_management/presentation/asset_list_screen.dart';
import '../features/project_management/presentation/project_list_screen.dart';
import '../features/watchlist/presentation/watchlist_screen.dart';
import '../screens/login_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/project_dashboard_screen.dart';
import '../screens/quick_check_screen.dart';
import '../screens/register_screen.dart';
import '../screens/scan_result_detail_screen.dart';
import '../screens/security_findings_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  GoRouter.optionURLReflectsImperativeAPIs = true;
  ref.listen(
      sessionStoreProvider.select(
          (session) => (session.user?.id, session.token)), (previous, next) {
    if (previous != next) {
      ref.invalidate(projectListProvider);
      ref.invalidate(assetListProvider);
      ref.invalidate(dashboardProvider);
      ref.invalidate(scanDetailProvider);
      ref.invalidate(securityFindingsProvider);
      ref.invalidate(followUpsProvider);
      ref.invalidate(applicationCatalogProvider);
      ref.invalidate(alertsProvider);
      ref.invalidate(scanActionProvider);
    }
  });
  final session = ref.read(sessionStoreProvider);
  final router = GoRouter(
    refreshListenable: session,
    initialLocation: '/projects',
    redirect: (context, state) {
      final isAuthRoute = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';
      if (session.token == null && !isAuthRoute) return '/login';
      if (session.token != null && isAuthRoute) return '/projects';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
          path: '/register',
          builder: (context, state) => const RegisterScreen()),
      GoRoute(
          path: '/projects',
          builder: (context, state) => const ProjectListScreen()),
      GoRoute(
          path: '/catalog',
          builder: (context, state) => const ApplicationCatalogScreen()),
      GoRoute(
        path: '/catalog/:assetId/check',
        builder: (context, state) =>
            QuickCheckScreen(catalogAssetId: state.pathParameters['assetId']!),
      ),
      GoRoute(
          path: '/follow-ups',
          builder: (context, state) => const FollowUpsScreen()),
      GoRoute(
          path: '/quick-check',
          builder: (context, state) => const QuickCheckScreen()),
      GoRoute(
          path: '/findings',
          builder: (context, state) => const SecurityFindingsScreen()),
      GoRoute(
          path: '/watchlist',
          builder: (context, state) => const WatchlistScreen()),
      GoRoute(
        path: '/projects/:id',
        builder: (context, state) =>
            ProjectDashboardScreen(projectId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/projects/:id/assets',
        builder: (context, state) =>
            AssetListScreen(projectId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/projects/:id/scan-results/:assetId',
        builder: (context, state) =>
            ScanResultDetailScreen(assetId: state.pathParameters['assetId']!),
      ),
      GoRoute(
        path: '/projects/:id/alerts',
        builder: (context, state) =>
            AlertsScreen(projectId: state.pathParameters['id']!),
      ),
      GoRoute(
          path: '/profile', builder: (context, state) => const ProfileScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

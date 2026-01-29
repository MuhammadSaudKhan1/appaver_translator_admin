import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'auth/login_page.dart';
import 'auth/auth_controller.dart';
import 'auth/auth_listenable.dart';
import 'widgets/admin_shell.dart';
import 'features/dashboard/dashboard_page.dart';
import 'features/ads/ads_page.dart';
import 'features/app_config/app_config_page.dart';
import 'features/database_version/database_version_page.dart';
import 'features/dictionary/dictionary_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authControllerProvider);
  final refresh = ref.watch(authListenableProvider);
  return GoRouter(
    refreshListenable: refresh,
    initialLocation: '/',
    redirect: (context, state) {
      final loggingIn = state.matchedLocation == '/login';
      if (!auth.isAuthenticated && !loggingIn) return '/login';
      if (auth.isAuthenticated && !auth.isAdmin) return '/login';
      if (auth.isAuthenticated && auth.isAdmin && loggingIn) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
      ShellRoute(
        builder: (context, state, child) => AdminShell(child: child),
        routes: [
          GoRoute(
              path: '/', builder: (context, state) => const DashboardPage()),
          GoRoute(path: '/ads', builder: (context, state) => const AdsPage()),
          GoRoute(
              path: '/app-config',
              builder: (context, state) => const AppConfigPage()),
          GoRoute(
              path: '/db-version',
              builder: (context, state) => const DatabaseVersionPage()),
          GoRoute(
              path: '/dictionary',
              builder: (context, state) => const DictionaryPage()),
        ],
      ),
    ],
  );
});

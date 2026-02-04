import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'widgets/admin_shell.dart';
import 'features/dashboard/dashboard_page.dart';
import 'features/ads/ads_page.dart';
import 'features/app_config/app_config_page.dart';
import 'features/database_version/database_version_page.dart';
import 'features/dictionary/dictionary_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authViewModelProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final loggingIn = state.matchedLocation == '/login';

      return authState.when(
        initial: () => loggingIn ? null : '/login',
        loading: () => null, // Don't redirect while loading
        authenticated: (user) {
          // User is authenticated and admin (checked in use case)
          if (loggingIn) return '/';
          return null;
        },
        unauthenticated: () => loggingIn ? null : '/login',
        error: (message) => loggingIn ? null : '/login',
      );
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPage(),
      ),
      ShellRoute(
        builder: (context, state, child) => AdminShell(child: child),
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const DashboardPage(),
          ),
          GoRoute(
            path: '/ads',
            builder: (context, state) => const AdsPage(),
          ),
          GoRoute(
            path: '/app-config',
            builder: (context, state) => const AppConfigPage(),
          ),
          GoRoute(
            path: '/db-version',
            builder: (context, state) => const DatabaseVersionPage(),
          ),
          GoRoute(
            path: '/dictionary',
            builder: (context, state) => const DictionaryPage(),
          ),
        ],
      ),
    ],
  );
});

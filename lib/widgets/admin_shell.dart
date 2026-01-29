import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../auth/auth_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AdminShell extends ConsumerWidget {
  final Widget child;
  const AdminShell({super.key, required this.child});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Panel'),
        actions: [
          if (auth.isAuthenticated)
            TextButton(
              onPressed: () {
                ref.read(authControllerProvider.notifier).logout();
                context.go('/login');
              },
              child: const Text('Logout'),
            ),
        ],
      ),
      body: Row(
        children: [
          NavigationRail(
            destinations: const [
              NavigationRailDestination(icon: Icon(Icons.dashboard), label: Text('Dashboard')),
              NavigationRailDestination(icon: Icon(Icons.campaign), label: Text('Ads')),
              NavigationRailDestination(icon: Icon(Icons.settings), label: Text('App Config')),
              NavigationRailDestination(icon: Icon(Icons.storage), label: Text('DB Version')),
              NavigationRailDestination(icon: Icon(Icons.book), label: Text('Dictionary')),
            ],
            selectedIndex: _indexForLocation(GoRouterState.of(context).uri.toString()),
            onDestinationSelected: (i) {
              switch (i) {
                case 0:
                  context.go('/');
                  break;
                case 1:
                  context.go('/ads');
                  break;
                case 2:
                  context.go('/app-config');
                  break;
                case 3:
                  context.go('/db-version');
                  break;
                case 4:
                  context.go('/dictionary');
                  break;
              }
            },
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

int _indexForLocation(String location) {
  if (location.startsWith('/ads')) return 1;
  if (location.startsWith('/app-config')) return 2;
  if (location.startsWith('/db-version')) return 3;
  if (location.startsWith('/dictionary')) return 4;
  return 0;
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/auth/presentation/providers/auth_providers.dart';

class AdminShell extends ConsumerWidget {
  final Widget child;
  const AdminShell({super.key, required this.child});
  
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authViewModelProvider);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Panel'),
        actions: [
          authState.maybeWhen(
            authenticated: (user) => TextButton(
              onPressed: () {
                ref.read(authViewModelProvider.notifier).logout();
              },
              child: const Text('Logout'),
            ),
            orElse: () => const SizedBox.shrink(),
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

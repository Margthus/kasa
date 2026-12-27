import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/assistant/presentation/assistant_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/knowledge/presentation/knowledge_screen.dart';
import '../../features/maps/presentation/maps_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/survival/presentation/survival_screen.dart';
import '../../features/system_manager/presentation/system_manager_screen.dart';
import '../../features/vault/presentation/vault_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/assistant',
        builder: (context, state) => const AssistantScreen(),
      ),
      GoRoute(
        path: '/knowledge',
        builder: (context, state) => const KnowledgeScreen(),
      ),
      GoRoute(
        path: '/maps',
        builder: (context, state) => const MapsScreen(),
      ),
      GoRoute(
        path: '/survival',
        builder: (context, state) => const SurvivalScreen(),
      ),
      GoRoute(
        path: '/vault',
        builder: (context, state) => const VaultScreen(),
      ),
      GoRoute(
        path: '/system-manager',
        builder: (context, state) => const SystemManagerScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});

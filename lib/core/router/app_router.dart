import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/assistant/presentation/assistant_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/emergency_tools/presentation/phrasebook_screen.dart';
import '../../features/knowledge/presentation/knowledge_screen.dart';
import '../../features/maps/presentation/maps_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/survival/presentation/survival_screen.dart';
import '../../features/system_manager/presentation/system_manager_screen.dart';
import '../../features/vault/presentation/vault_screen.dart';
import 'kasa_shell_scaffold.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      ShellRoute(
        builder: (context, state, child) => KasaShellScaffold(
          currentLocation: state.uri.path,
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: DashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/assistant',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AssistantScreen(),
            ),
          ),
          GoRoute(
            path: '/maps',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: MapsScreen(),
            ),
          ),
          GoRoute(
            path: '/system-manager',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SystemManagerScreen(),
            ),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SettingsScreen(),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/knowledge',
        builder: (context, state) => const KnowledgeScreen(),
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
        path: '/phrasebook',
        builder: (context, state) => const PhrasebookScreen(),
      ),
    ],
  );
});

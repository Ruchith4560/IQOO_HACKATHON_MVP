import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../data/repositories/analysis_repository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/services/image_service.dart';
import '../../data/services/ocr_service.dart';
import '../../data/services/voice_service.dart';
import '../features/analysis/views/analysis_detail_screen.dart';
import '../features/auth/views/auth_screen.dart';
import '../features/history/views/history_screen.dart';
import '../features/home/views/home_screen.dart';
import '../features/settings/views/settings_screen.dart';

GoRouter createAppRouter({
  required AuthRepository authRepository,
  required AnalysisRepository analysisRepository,
  required ImageService imageService,
  required OcrService ocrService,
  required VoiceService voiceService,
}) {
  return GoRouter(
    initialLocation: '/home',
    refreshListenable: authRepository,
    redirect: (context, state) {
      if (!authRepository.initialized) return '/splash';

      final loggedIn = authRepository.isAuthenticated;
      final location = state.matchedLocation;

      if (!loggedIn) {
        return location == '/auth' ? null : '/auth';
      }
      if (location == '/auth' || location == '/splash') {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const _SplashScreen(),
      ),
      GoRoute(
        path: '/auth',
        builder: (context, state) => AuthScreen(authRepository: authRepository),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _AppShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => HomeScreen(
                  authRepository: authRepository,
                  analysisRepository: analysisRepository,
                  imageService: imageService,
                  ocrService: ocrService,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/history',
                builder: (context, state) =>
                    HistoryScreen(analysisRepository: analysisRepository),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => SettingsScreen(
                  authRepository: authRepository,
                  analysisRepository: analysisRepository,
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/analyses/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return AnalysisDetailScreen(
            analysisId: id,
            analysisRepository: analysisRepository,
            authRepository: authRepository,
            voiceService: voiceService,
          );
        },
      ),
    ],
  );
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 32,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'SnapSense AI',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppShellScaffold extends StatelessWidget {
  const _AppShellScaffold({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _goBranch(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: _goBranch,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

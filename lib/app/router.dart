import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/audio_loop/presentation/commute_mode_screen.dart';
import '../features/auth/presentation/google_sign_in_screen.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/bible_reader/presentation/bible_reader_screen.dart';
import '../features/brain_games/presentation/game_runner_screen.dart';
import '../features/brain_games/presentation/games_hub_screen.dart';
import '../features/daily_widget/presentation/daily_drill_screen.dart';
import '../features/learning_path/presentation/learning_path_screen.dart';
import '../features/lesson/data/lesson_models.dart';
import '../features/lesson/presentation/lesson_screen.dart';
import '../features/memorizer/presentation/memorizer_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/social/presentation/friends_screen.dart';
import 'app_shell.dart';

class _RouterAuthRefreshNotifier extends ChangeNotifier {
  void trigger() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterAuthRefreshNotifier();
  ref.listen(authStateProvider, (_, _) => refreshNotifier.trigger());
  ref.onDispose(refreshNotifier.dispose);

  final telemetryObserver =
      ref.read(firebaseTelemetryProvider).createRouteObserver();

  return GoRouter(
    initialLocation: '/learn',
    refreshListenable: refreshNotifier,
    observers: [
      ?telemetryObserver,
    ],
    redirect: (context, state) {
      final authAsync = ref.read(authStateProvider);
      final user = authAsync.hasValue
          ? authAsync.value
          : ref.read(authServiceProvider).currentUser;
      final loggingIn = state.matchedLocation == '/auth';

      if (user == null) {
        return loggingIn ? null : '/auth';
      }
      if (loggingIn) {
        return '/learn';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/auth',
        pageBuilder: (context, state) => const NoTransitionPage(
          child: GoogleSignInScreen(),
        ),
      ),
      GoRoute(
        path: '/lesson',
        builder: (context, state) {
          final args = state.extra as LessonLaunchArgs? ??
              const LessonLaunchArgs(
                title: 'Lesson',
                bookId: 'GEN',
                chapterNumber: 1,
                startVerse: 1,
                endVerse: 5,
              );
          return LessonScreen(args: args);
        },
      ),
      GoRoute(
        path: '/memorizer',
        builder: (context, state) => const MemorizerScreen(),
      ),
      GoRoute(
        path: '/commute',
        builder: (context, state) => const CommuteModeScreen(),
      ),
      GoRoute(
        path: '/daily-drill/:verseId',
        builder: (context, state) => DailyDrillScreen(
          verseId: state.pathParameters['verseId'] ?? 'GEN_01_01',
        ),
      ),
      GoRoute(
        path: '/games/daily-mix',
        builder: (context, state) => const DailyMixRunnerScreen(),
      ),
      GoRoute(
        path: '/games/:gameId',
        builder: (context, state) => MiniGameRunnerScreen(
          gameId: state.pathParameters['gameId'] ?? 'word_rain',
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/learn',
                builder: (context, state) => const LearningPathScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/games',
                builder: (context, state) => const GamesHubScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/reader',
                builder: (context, state) => const BibleReaderScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/friends',
                builder: (context, state) => const FriendsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Route not found: ${state.uri}'),
      ),
    ),
  );
});

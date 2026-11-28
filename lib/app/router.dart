import 'package:animations/animations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_motion.dart';
import '../features/audio_loop/presentation/commute_mode_screen.dart';
import '../features/auth/presentation/google_sign_in_screen.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/avatar/presentation/avatar_studio_screen.dart';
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

CustomTransitionPage<void> _sharedAxisPage({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
  SharedAxisTransitionType type = SharedAxisTransitionType.horizontal,
}) {
  final duration = AppMotion.effectiveDuration(context, AppMotion.normal);
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (duration == Duration.zero) return child;
      return SharedAxisTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        transitionType: type,
        fillColor: Colors.transparent,
        child: child,
      );
    },
  );
}

CustomTransitionPage<void> _fadeThroughPage({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  final duration = AppMotion.effectiveDuration(context, AppMotion.normal);
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (duration == Duration.zero) return child;
      return FadeThroughTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        fillColor: Colors.transparent,
        child: child,
      );
    },
  );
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
        pageBuilder: (context, state) {
          final args = state.extra as LessonLaunchArgs? ??
              const LessonLaunchArgs(
                title: 'Lesson',
                bookId: 'GEN',
                chapterNumber: 1,
                startVerse: 1,
                endVerse: 5,
              );
          return _sharedAxisPage(
            context: context,
            state: state,
            type: SharedAxisTransitionType.vertical,
            child: LessonScreen(args: args),
          );
        },
      ),
      GoRoute(
        path: '/memorizer',
        pageBuilder: (context, state) => _sharedAxisPage(
          context: context,
          state: state,
          child: const MemorizerScreen(),
        ),
      ),
      GoRoute(
        path: '/commute',
        pageBuilder: (context, state) => _sharedAxisPage(
          context: context,
          state: state,
          child: const CommuteModeScreen(),
        ),
      ),
      GoRoute(
        path: '/profile/avatar-studio',
        pageBuilder: (context, state) => _sharedAxisPage(
          context: context,
          state: state,
          child: const AvatarStudioScreen(),
        ),
      ),
      GoRoute(
        path: '/daily-drill/:verseId',
        pageBuilder: (context, state) => _sharedAxisPage(
          context: context,
          state: state,
          type: SharedAxisTransitionType.vertical,
          child: DailyDrillScreen(
            verseId: state.pathParameters['verseId'] ?? 'GEN_01_01',
          ),
        ),
      ),
      GoRoute(
        path: '/games/daily-mix',
        pageBuilder: (context, state) => _sharedAxisPage(
          context: context,
          state: state,
          type: SharedAxisTransitionType.vertical,
          child: const DailyMixRunnerScreen(),
        ),
      ),
      GoRoute(
        path: '/games/:gameId',
        pageBuilder: (context, state) => _sharedAxisPage(
          context: context,
          state: state,
          type: SharedAxisTransitionType.scaled,
          child: MiniGameRunnerScreen(
            gameId: state.pathParameters['gameId'] ?? 'word_rain',
          ),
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
                pageBuilder: (context, state) => _fadeThroughPage(
                  context: context,
                  state: state,
                  child: const LearningPathScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/games',
                pageBuilder: (context, state) => _fadeThroughPage(
                  context: context,
                  state: state,
                  child: const GamesHubScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/reader',
                pageBuilder: (context, state) => _fadeThroughPage(
                  context: context,
                  state: state,
                  child: const BibleReaderScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/friends',
                pageBuilder: (context, state) => _fadeThroughPage(
                  context: context,
                  state: state,
                  child: const FriendsScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                pageBuilder: (context, state) => _fadeThroughPage(
                  context: context,
                  state: state,
                  child: const ProfileScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                pageBuilder: (context, state) => _fadeThroughPage(
                  context: context,
                  state: state,
                  child: const SettingsScreen(),
                ),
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

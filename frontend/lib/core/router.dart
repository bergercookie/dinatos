import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/activities/activity_form_screen.dart';
import '../features/admin/admin_screen.dart';
import '../features/api_keys/api_keys_screen.dart';
import '../features/activities/activity_list_screen.dart';
import '../features/activities/live/activity_summary_screen.dart';
import '../features/activities/live/live_activity_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/calendar/calendar_feed_screen.dart';
import '../features/calendar/planned_workout_screen.dart';
import '../features/calendar/start_planned_workout.dart';
import '../features/auth/register_screen.dart';
import '../features/docs/api_docs_screen.dart';
import '../features/exercises/exercise_form_screen.dart';
import '../features/exercises/exercise_list_screen.dart';
import '../features/exercises/exercise_tutorial_screen.dart';
import '../features/home/app_shell.dart';
import '../features/progress/exercise_progress_screen.dart';
import '../features/measurements/measurement_form_screen.dart';
import '../features/measurements/measurement_list_screen.dart';
import '../features/imports/hevy_import_screen.dart';
import '../features/imports/intervals_import_screen.dart';
import '../features/profile/about_screen.dart';
import '../features/profile/import_export_screen.dart';
import '../features/personas/persona_screen.dart';
import '../features/stats/stats_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/routines/routine_form_screen.dart';
import '../features/routines/routine_list_screen.dart';
import '../features/routines/start_routine_screen.dart';
import 'auth/auth_notifier.dart';
import 'auth/auth_state.dart';

/// Bridges a Riverpod provider to the `Listenable` go_router's `redirect`
/// wants re-evaluated on -- otherwise a state change (e.g. a 401 flipping
/// [AuthAuthenticated] to [AuthUnauthenticated]) would sit unrouted until
/// the next unrelated navigation.
class _AuthRefreshNotifier extends ChangeNotifier {
  _AuthRefreshNotifier(Ref ref) {
    ref.listen<AuthState>(authNotifierProvider, (_, _) => notifyListeners());
  }
}

/// The in-app path a sign-in should return to, if [from] is one. Only plain
/// in-app paths qualify: anything absolute or protocol-relative, and the
/// sign-in screens themselves, fall back to the default.
String? _safeReturnPath(String? from) {
  if (from == null || !from.startsWith('/') || from.startsWith('//')) return null;
  if (from.startsWith('/login') || from.startsWith('/register')) return null;
  return from;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefreshNotifier(ref);
  return GoRouter(
    // The Home tab (the activities list) is where the app opens.
    initialLocation: '/activities',
    refreshListenable: refresh,
    redirect: (context, state) {
      final authState = ref.read(authNotifierProvider);
      final loggingIn = state.matchedLocation == '/login' || state.matchedLocation == '/register';
      if (authState is AuthUnknown) {
        return null;
      }
      if (authState is! AuthAuthenticated) {
        // Remember where they were headed, so a shortcut or bookmark survives
        // the sign-in instead of landing on Activities.
        if (loggingIn) return null;
        return '/login?from=${Uri.encodeQueryComponent(state.uri.toString())}';
      }
      if (loggingIn) {
        return _safeReturnPath(state.uri.queryParameters['from']) ?? '/activities';
      }
      // Server administration is for administrators; the server enforces it too,
      // this only keeps a member from landing on an error screen.
      if (state.matchedLocation == '/profile/admin' && !authState.user.isAdmin) {
        return '/profile';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
      // A top-level route rather than another /profile/... sub-route: the web
      // embed is a platform view filling the whole body, and a bottom nav bar
      // (plus the semantics tree a shell brings) only gets in the way of it.
      GoRoute(path: '/docs', builder: (context, state) => const ApiDocsScreen()),
      // Where a routine's home-screen shortcut lands. Top level, outside the
      // shell, so the screen is replaced (not kept alive in the Routines
      // branch) once the workout opens.
      GoRoute(
        path: '/routines/:id/start',
        builder: (context, state) =>
            StartRoutineScreen(routineId: int.parse(state.pathParameters['id']!)),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/exercises',
                builder: (context, state) => const ExerciseListScreen(),
                routes: [
                  GoRoute(path: 'new', builder: (context, state) => const ExerciseFormScreen()),
                  GoRoute(
                    path: ':id/edit',
                    builder: (context, state) =>
                        ExerciseFormScreen(exerciseId: int.parse(state.pathParameters['id']!)),
                  ),
                  GoRoute(
                    path: ':id/progress',
                    builder: (context, state) =>
                        ExerciseProgressScreen(exerciseId: int.parse(state.pathParameters['id']!)),
                  ),
                  GoRoute(
                    path: ':id/tutorial',
                    builder: (context, state) =>
                        ExerciseTutorialScreen(exerciseId: int.parse(state.pathParameters['id']!)),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/routines',
                builder: (context, state) => const RoutineListScreen(),
                routes: [
                  GoRoute(path: 'new', builder: (context, state) => const RoutineFormScreen()),
                  GoRoute(
                    path: ':id',
                    builder: (context, state) =>
                        RoutineFormScreen(routineId: int.parse(state.pathParameters['id']!)),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/activities',
                builder: (context, state) => const ActivityListScreen(),
                routes: [
                  GoRoute(path: 'new', builder: (context, state) => const ActivityFormScreen()),
                  GoRoute(path: 'live', builder: (context, state) => const LiveActivityScreen()),
                  GoRoute(
                    path: 'plan/new',
                    builder: (context, state) => PlannedWorkoutScreen(
                      initialDate: DateTime.tryParse(state.uri.queryParameters['date'] ?? ''),
                    ),
                  ),
                  GoRoute(
                    path: 'plan/:id',
                    builder: (context, state) =>
                        PlannedWorkoutScreen(plannedId: int.parse(state.pathParameters['id']!)),
                    routes: [
                      GoRoute(
                        path: 'start',
                        builder: (context, state) => StartPlannedWorkoutScreen(
                          plannedId: int.parse(state.pathParameters['id']!),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(path: 'stats', builder: (context, state) => const StatsScreen()),
                  GoRoute(path: 'personas', builder: (context, state) => const PersonaScreen()),
                  GoRoute(
                    path: 'live/summary',
                    builder: (context, state) => const ActivitySummaryScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (context, state) =>
                        ActivityFormScreen(activityId: int.parse(state.pathParameters['id']!)),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/measurements',
                builder: (context, state) => const MeasurementListScreen(),
                routes: [
                  GoRoute(path: 'new', builder: (context, state) => const MeasurementFormScreen()),
                  GoRoute(
                    path: ':id',
                    builder: (context, state) => MeasurementFormScreen(
                      measurementId: int.parse(state.pathParameters['id']!),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'import-export',
                    builder: (context, state) => const ImportExportScreen(),
                    routes: [
                      // Children, so their back button returns to the
                      // Import and export screen, not to Settings.
                      GoRoute(path: 'hevy', builder: (context, state) => const HevyImportScreen()),
                      GoRoute(
                        path: 'intervals',
                        builder: (context, state) => const IntervalsImportScreen(),
                      ),
                    ],
                  ),
                  // The importers' former paths (before the Import and export
                  // screen existed) still work, e.g. from a bookmarked web URL.
                  GoRoute(
                    path: 'import-hevy',
                    redirect: (context, state) => '/profile/import-export/hevy',
                  ),
                  GoRoute(
                    path: 'import-intervals',
                    redirect: (context, state) => '/profile/import-export/intervals',
                  ),
                  GoRoute(path: 'about', builder: (context, state) => const AboutScreen()),
                  GoRoute(path: 'api-keys', builder: (context, state) => const ApiKeysScreen()),
                  GoRoute(
                    path: 'calendar-feed',
                    builder: (context, state) => const CalendarFeedScreen(),
                  ),
                  GoRoute(path: 'admin', builder: (context, state) => const AdminScreen()),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

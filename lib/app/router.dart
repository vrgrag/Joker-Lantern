import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../dev/design_system_gallery.dart';
import '../features/boot/application/boot_controller.dart';
import '../features/boot/presentation/boot_screen.dart';
import '../features/catalog/presentation/catalog_screen.dart';
import '../features/catalog/presentation/festival_screen.dart';
import '../features/catalog/presentation/phrases_screen.dart';
import '../features/learn/presentation/learn_screen.dart';
import '../features/learn/presentation/review_screen.dart';
import '../features/legal/presentation/legal_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/trips/presentation/new_trip_screen.dart';
import '../features/trips/presentation/trip_screen.dart';
import '../features/trips/presentation/trips_screen.dart';
import 'app_shell.dart';
import 'route_not_found_screen.dart';
import 'sections.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Screen for each top-level section, in [AppSection] order.
Widget _sectionScreen(AppSection section) => switch (section) {
  AppSection.catalog => const CatalogScreen(),
  AppSection.learn => const LearnScreen(),
  AppSection.trips => const TripsScreen(),
  AppSection.profile => const ProfileScreen(),
};

/// Screens that live inside a section rather than beside it.
///
/// Nesting them under the branch keeps the rail on screen and gives each
/// section its own back stack, so returning to Festivals returns to the list
/// you left rather than to the top.
List<RouteBase> _sectionRoutes(AppSection section) => switch (section) {
  AppSection.catalog => [
    GoRoute(
      path: 'festival/:id',
      builder: (context, state) =>
          FestivalScreen(id: state.pathParameters['id']!),
      routes: [
        GoRoute(
          path: 'phrases',
          builder: (context, state) =>
              PhrasesScreen(festivalId: state.pathParameters['id']!),
        ),
      ],
    ),
  ],
  AppSection.learn => [
    GoRoute(path: 'review', builder: (context, state) => const ReviewScreen()),
  ],
  AppSection.trips => [
    GoRoute(
      path: 'new',
      builder: (context, state) => NewTripScreen(
        festivalId: state.uri.queryParameters['festival'],
      ),
    ),
    GoRoute(
      path: ':id',
      builder: (context, state) => TripScreen(
        id: int.tryParse(state.pathParameters['id'] ?? '') ?? -1,
      ),
    ),
  ],
  AppSection.profile => [
    GoRoute(
      path: 'settings',
      builder: (context, state) => const SettingsScreen(),
    ),
  ],
};

final routerProvider = Provider<GoRouter>((ref) {
  // Where the user was actually heading when start-up intercepted them.
  String? pendingLocation;

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: BootScreen.path,
    debugLogDiagnostics: kDebugMode,
    refreshListenable: ref.watch(bootRefreshProvider),
    errorBuilder: (context, state) =>
        RouteNotFoundScreen(location: state.uri.toString()),
    // Nothing outside the launch screen is reachable until start-up has
    // finished, so a deep link opened from cold is held here and then
    // delivered rather than dropped.
    redirect: (context, state) {
      final ready = ref.read(bootHandoffProvider);
      final atBoot = state.matchedLocation == BootScreen.path;

      if (!ready) {
        if (atBoot) return null;
        pendingLocation = state.uri.toString();
        return BootScreen.path;
      }

      if (!atBoot) return null;
      final destination = pendingLocation ?? AppSection.catalog.path;
      pendingLocation = null;
      return destination;
    },
    routes: [
      GoRoute(
        path: BootScreen.path,
        builder: (context, state) => const BootScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          for (final section in AppSection.values)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: section.path,
                  name: section.name,
                  builder: (context, state) => _sectionScreen(section),
                  routes: _sectionRoutes(section),
                ),
              ],
            ),
        ],
      ),
      // Debug-only entry point for reviewing the visual language. Excluded
      // from release builds by the `kDebugMode` guard below.
      // Legal documents sit outside the shell: they are full-screen reading,
      // and reachable from settings as well as from a store listing link.
      GoRoute(
        path: '/legal/:slug',
        builder: (context, state) {
          final document = LegalDocument.bySlug(state.pathParameters['slug']);
          return document == null
              ? RouteNotFoundScreen(location: state.uri.toString())
              : LegalScreen(document: document);
        },
      ),
      // Debug-only entry point for reviewing the visual language. Excluded
      // from release builds by the `kDebugMode` guard below.
      if (kDebugMode)
        GoRoute(
          path: '/dev/design',
          builder: (context, state) => const DesignSystemGallery(),
        ),
    ],
  );
});

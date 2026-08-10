import 'package:flutter/material.dart';

import '../core/widgets/lantern_rail.dart';

/// The four top-level sections of the app, in rail order.
///
/// Routing, the section switcher and deep links all read from this one list,
/// so a section cannot exist in the navigation but not in the router.
enum AppSection {
  catalog(
    path: '/catalog',
    label: 'Festivals',
    icon: Icons.festival_rounded,
    tooltip: 'Browse carnivals and festivals of light',
  ),
  learn(
    path: '/learn',
    label: 'Learn',
    icon: Icons.auto_stories_rounded,
    tooltip: 'Review what you have read and test yourself',
  ),
  trips(
    path: '/trips',
    label: 'Trips',
    icon: Icons.luggage_rounded,
    tooltip: 'Plan a visit and track what to pack',
  ),
  profile(
    path: '/profile',
    label: 'You',
    icon: Icons.person_rounded,
    tooltip: 'Your progress, goals and settings',
  );

  const AppSection({
    required this.path,
    required this.label,
    required this.icon,
    required this.tooltip,
  });

  final String path;
  final String label;
  final IconData icon;
  final String tooltip;

  RailDestination get destination =>
      RailDestination(icon: icon, label: label, tooltip: tooltip);

  static List<RailDestination> get destinations => [
    for (final section in values) section.destination,
  ];
}

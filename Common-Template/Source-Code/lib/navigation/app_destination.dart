import 'package:flutter/material.dart';

/// Top-level navigation destinations for the signed-in app shell.
enum AppDestination {
  dashboard(
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard_rounded,
    keyName: 'nav-dashboard',
  ),
  addRecord(
    label: 'Add Record',
    icon: Icons.add_circle_outline_rounded,
    selectedIcon: Icons.add_circle_rounded,
    keyName: 'nav-add-record',
  ),
  allRecords(
    label: 'All Records',
    icon: Icons.folder_copy_outlined,
    selectedIcon: Icons.folder_copy_rounded,
    keyName: 'nav-all-records',
  ),
  categories(
    label: 'Categories',
    icon: Icons.grid_view_outlined,
    selectedIcon: Icons.grid_view_rounded,
    keyName: 'nav-categories',
  ),
  search(
    label: 'Search',
    icon: Icons.search_rounded,
    selectedIcon: Icons.search_rounded,
    keyName: 'nav-search',
  ),
  profile(
    label: 'Profile',
    icon: Icons.person_outline_rounded,
    selectedIcon: Icons.person_rounded,
    keyName: 'nav-profile',
  ),
  settings(
    label: 'Settings',
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings_rounded,
    keyName: 'nav-settings',
  );

  const AppDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.keyName,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String keyName;

  /// Add Record launches a screen instead of replacing the current tab.
  bool get isAction => this == AppDestination.addRecord;

  ValueKey<String> get navKey => ValueKey<String>(keyName);
}

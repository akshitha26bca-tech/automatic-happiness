import 'package:flutter/material.dart';

import '../models/health_category.dart';
import '../navigation/app_destination.dart';
import '../state/auth_controller.dart';
import '../state/locker_controller.dart';
import '../theme/app_layout.dart';
import 'categories_screen.dart';
import 'dashboard_screen.dart';
import 'locker_screen.dart';
import 'profile_screen.dart';
import 'record_form_screen.dart';
import 'records_screen.dart';
import 'search_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.controller,
    required this.authController,
  });

  final LockerController controller;
  final AuthController authController;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  /// Destinations rendered inside the [IndexedStack]. Add Record is an action.
  static const List<AppDestination> _tabDestinations = <AppDestination>[
    AppDestination.dashboard,
    AppDestination.allRecords,
    AppDestination.categories,
    AppDestination.search,
    AppDestination.profile,
    AppDestination.settings,
  ];

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  AppDestination _selected = AppDestination.dashboard;

  int get _selectedIndex {
    final index = _tabDestinations.indexOf(_selected);
    return index < 0 ? 0 : index;
  }

  Future<void> _openCreateRecord({
    HealthCategory? initialCategory,
    bool showInAllRecords = false,
  }) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) => RecordFormScreen(
          controller: widget.controller,
          initialCategory: initialCategory,
        ),
      ),
    );
    if (!mounted || saved != true) return;
    if (showInAllRecords) {
      widget.controller.clearFilters();
      setState(() {
        _selected = AppDestination.allRecords;
      });
    }
  }

  void _handleDestination(AppDestination destination) {
    if (destination.isAction) {
      _openCreateRecord(showInAllRecords: true);
      return;
    }
    if (_selected == destination) return;
    setState(() {
      _selected = destination;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final theme = Theme.of(context);

    if (controller.isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                'Opening your local Health Record Locker...',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      );
    }

    final isWide = AppLayout.usesWideNavigation(context);
    final content = IndexedStack(
      index: _selectedIndex,
      children: <Widget>[
        DashboardScreen(
          controller: controller,
          authController: widget.authController,
          onNavigate: _handleDestination,
          onAddRecord: () => _openCreateRecord(showInAllRecords: true),
          onAddRecordInCategory: (category) => _openCreateRecord(
            initialCategory: category,
          ),
        ),
        RecordsScreen(
          controller: controller,
          onAddRecord: () => _openCreateRecord(showInAllRecords: true),
        ),
        CategoriesScreen(
          controller: controller,
          onAddInCategory: (category) => _openCreateRecord(
            initialCategory: category,
          ),
        ),
        SearchScreen(
          controller: controller,
          onAddRecord: () => _openCreateRecord(showInAllRecords: true),
        ),
        ProfileScreen(
          authController: widget.authController,
          embedded: true,
        ),
        LockerScreen(
          controller: controller,
          authController: widget.authController,
          onAddRecord: () => _openCreateRecord(showInAllRecords: true),
          onOpenProfile: () => _handleDestination(AppDestination.profile),
          embedded: true,
        ),
      ],
    );

    if (isWide) {
      return Scaffold(
        body: Row(
          children: <Widget>[
            _SideNavigation(
              selected: _selected,
              authController: widget.authController,
              onDestinationSelected: _handleDestination,
            ),
            Expanded(
              child: SafeArea(
                left: false,
                child: content,
              ),
            ),
          ],
        ),
      );
    }

    final showFab = _selected == AppDestination.allRecords ||
        _selected == AppDestination.categories ||
        _selected == AppDestination.search;

    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        leading: IconButton(
          key: const ValueKey<String>('nav-drawer-button'),
          tooltip: 'Open navigation menu',
          icon: const Icon(Icons.menu_rounded),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: const Text('Health Record Locker'),
      ),
      drawer: _CompactNavigation(
        selected: _selected,
        authController: widget.authController,
        onDestinationSelected: _handleDestination,
      ),
      body: SafeArea(
        top: false,
        child: content,
      ),
      floatingActionButton: showFab
          ? FloatingActionButton.extended(
              key: const ValueKey<String>('shell-add-record-fab'),
              onPressed: () => _openCreateRecord(showInAllRecords: true),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Record'),
            )
          : null,
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[
            colorScheme.primary,
            colorScheme.secondary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(
        Icons.health_and_safety_rounded,
        color: colorScheme.onPrimary,
        size: size * 0.56,
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    super.key,
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final AppDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isAction = destination.isAction;

    final Color background;
    final Color foreground;
    final Color iconColor;

    if (isAction) {
      background = colorScheme.primary;
      foreground = colorScheme.onPrimary;
      iconColor = colorScheme.onPrimary;
    } else if (selected) {
      background = colorScheme.primaryContainer;
      foreground = colorScheme.onPrimaryContainer;
      iconColor = colorScheme.onPrimaryContainer;
    } else {
      background = Colors.transparent;
      foreground = colorScheme.onSurface;
      iconColor = colorScheme.onSurfaceVariant;
    }

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 46,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: <Widget>[
                  Icon(
                    selected ? destination.selectedIcon : destination.icon,
                    size: 21,
                    color: iconColor,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      destination.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: foreground,
                        fontWeight: selected || isAction
                            ? FontWeight.w800
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                  if (selected)
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: foreground,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UserFooter extends StatelessWidget {
  const _UserFooter({
    required this.authController,
    required this.onTap,
  });

  final AuthController authController;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final user = authController.currentUser;
    if (user == null) return const SizedBox.shrink();

    return InkWell(
      key: const ValueKey<String>('nav-user-footer'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Row(
          children: <Widget>[
            CircleAvatar(
              radius: 19,
              backgroundColor: colorScheme.primaryContainer,
              foregroundColor: colorScheme.onPrimaryContainer,
              child: Text(
                user.initials,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    user.fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    user.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _SideNavigation extends StatelessWidget {
  const _SideNavigation({
    required this.selected,
    required this.authController,
    required this.onDestinationSelected,
  });

  final AppDestination selected;
  final AuthController authController;
  final ValueChanged<AppDestination> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      key: const ValueKey<String>('wide-navigation'),
      width: 256,
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border(
          right: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
              child: Row(
                children: <Widget>[
                  const _BrandMark(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          'Health Record Locker',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Personal health records',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(left: 8, bottom: 8),
                    child: Text(
                      'MENU',
                      style: theme.textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  for (final destination in AppDestination.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: _NavItem(
                        key: destination.navKey,
                        destination: destination,
                        selected:
                            !destination.isAction && destination == selected,
                        onTap: () => onDestinationSelected(destination),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer
                      .withAlpha(isDark ? 70 : 130),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.shield_outlined,
                      size: 18,
                      color: colorScheme.onPrimaryContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Offline-first storage. Private to this device.',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (authController.currentUser != null) ...<Widget>[
              const Divider(height: 1),
              _UserFooter(
                authController: authController,
                onTap: () => onDestinationSelected(AppDestination.profile),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CompactNavigation extends StatelessWidget {
  const _CompactNavigation({
    required this.selected,
    required this.authController,
    required this.onDestinationSelected,
  });

  final AppDestination selected;
  final AuthController authController;
  final ValueChanged<AppDestination> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Drawer(
      key: const ValueKey<String>('nav-drawer'),
      backgroundColor: theme.cardColor,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Row(
                children: <Widget>[
                  const _BrandMark(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          'Health Record Locker',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Personal health records',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                children: <Widget>[
                  for (final destination in AppDestination.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: _NavItem(
                        key: destination.navKey,
                        destination: destination,
                        selected:
                            !destination.isAction && destination == selected,
                        onTap: () {
                          Navigator.of(context).pop();
                          onDestinationSelected(destination);
                        },
                      ),
                    ),
                ],
              ),
            ),
            if (authController.currentUser != null) ...<Widget>[
              const Divider(height: 1),
              _UserFooter(
                authController: authController,
                onTap: () {
                  Navigator.of(context).pop();
                  onDestinationSelected(AppDestination.profile);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

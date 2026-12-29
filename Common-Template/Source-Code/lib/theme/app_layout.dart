import 'package:flutter/material.dart';

/// Window size classes used across the app.
///
/// Phones are below [compact], tablets sit between [compact] and [medium],
/// and desktop-class screens are [medium] and above.
class AppBreakpoints {
  AppBreakpoints._();

  static const double compact = 600;
  static const double medium = 900;
  static const double expanded = 1200;
}

/// Consistent spacing scale (4pt grid).
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double section = 32;
}

/// Consistent corner radius scale for cards, fields, and panels.
class AppRadius {
  AppRadius._();

  static const double sm = 10;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 24;
}

/// Shared responsive measurements and helpers.
class AppLayout {
  AppLayout._();

  static const double maxContentWidth = 1240;

  static double screenWidth(BuildContext context) =>
      MediaQuery.of(context).size.width;

  /// Adaptive horizontal page padding: 16 (phone), 24 (large phone/small
  /// tablet), 32 (tablet), 40 (desktop).
  static double horizontalPadding(BuildContext context) {
    final width = screenWidth(context);
    if (width < AppBreakpoints.compact) return AppSpacing.lg;
    if (width < AppBreakpoints.medium) return AppSpacing.xxl;
    if (width < AppBreakpoints.expanded) return AppSpacing.section;
    return 40;
  }

  static EdgeInsets pagePadding(
    BuildContext context, {
    double top = AppSpacing.lg,
    double bottom = AppSpacing.section,
  }) {
    final horizontal = horizontalPadding(context);
    return EdgeInsets.fromLTRB(horizontal, top, horizontal, bottom);
  }

  static bool isCompact(BuildContext context) =>
      screenWidth(context) < AppBreakpoints.compact;

  static bool usesWideNavigation(BuildContext context) =>
      screenWidth(context) >= AppBreakpoints.medium;

  /// Number of columns that fit for a minimum item width inside the current
  /// page width (screen width minus horizontal padding).
  static int columnsForWidth(
    double availableWidth, {
    int minColumns = 1,
    int maxColumns = 4,
    double minItemWidth = 160,
    double spacing = AppSpacing.md,
  }) {
    if (availableWidth <= 0) return minColumns;
    final columns = ((availableWidth + spacing) / (minItemWidth + spacing))
        .floor();
    return columns.clamp(minColumns, maxColumns).toInt();
  }
}

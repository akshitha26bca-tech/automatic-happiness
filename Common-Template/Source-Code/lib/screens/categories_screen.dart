import 'package:flutter/material.dart';

import '../models/health_category.dart';
import '../state/locker_controller.dart';
import '../theme/app_layout.dart';
import '../utils/date_formatter.dart';
import '../widgets/app_card.dart';
import '../widgets/responsive_layout.dart';
import 'category_detail_screen.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({
    super.key,
    required this.controller,
    required this.onAddInCategory,
  });

  final LockerController controller;
  final void Function(HealthCategory category) onAddInCategory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final horizontalPadding = AppLayout.horizontalPadding(context);
    final bottomPadding =
        AppLayout.usesWideNavigation(context) ? 40.0 : 108.0;

    return SingleChildScrollView(
      key: const ValueKey<String>('categories-screen'),
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        AppSpacing.xl,
        horizontalPadding,
        bottomPadding,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const PageHeading(
                title: 'Categories',
                subtitle:
                    'Browse medical documents grouped like local folders.',
              ),
              const SizedBox(height: AppSpacing.lg),
              ResponsiveCardGrid(
                minItemWidth: 400,
                maxColumns: 2,
                spacing: AppSpacing.md,
                children: HealthCategory.values.map((category) {
                  final count = controller.countForCategory(category);
                  final latestDate =
                      controller.latestDateForCategory(category);
                  final accent = category.accentColor;

                  return AppCard(
                    key: ValueKey<String>('category-card-${category.id}'),
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    onTap: () {
                      Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (context) => CategoryDetailScreen(
                            controller: controller,
                            category: category,
                            onAddRecord: () => onAddInCategory(category),
                          ),
                        ),
                      );
                    },
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: accent.withAlpha(isDark ? 60 : 28),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            category.icon,
                            color: isDark ? Colors.white : accent,
                            size: 25,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                category.label,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                category.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              if (latestDate != null) ...<Widget>[
                                const SizedBox(height: 6),
                                Text(
                                  'Latest: ${DateFormatter.formatShortDate(latestDate)}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: count > 0
                                    ? colorScheme.primaryContainer
                                    : colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$count',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: count > 0
                                      ? colorScheme.onPrimaryContainer
                                      : colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

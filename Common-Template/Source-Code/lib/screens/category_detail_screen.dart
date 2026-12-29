import 'package:flutter/material.dart';

import '../models/health_category.dart';
import '../state/locker_controller.dart';
import '../theme/app_layout.dart';
import '../widgets/empty_state.dart';
import '../widgets/record_card.dart';
import '../widgets/responsive_layout.dart';
import 'record_detail_screen.dart';

class CategoryDetailScreen extends StatefulWidget {
  const CategoryDetailScreen({
    super.key,
    required this.controller,
    required this.category,
    required this.onAddRecord,
  });

  final LockerController controller;
  final HealthCategory category;
  final VoidCallback onAddRecord;

  @override
  State<CategoryDetailScreen> createState() => _CategoryDetailScreenState();
}

class _CategoryDetailScreenState extends State<CategoryDetailScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = AppLayout.horizontalPadding(context);

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final records = widget.controller.recordsForCategory(
          widget.category,
          query: _query,
        );
        return Scaffold(
          appBar: AppBar(
            title: Text(widget.category.label),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: widget.onAddRecord,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Here'),
          ),
          body: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              AppSpacing.sm,
              horizontalPadding,
              100,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() {
                          _query = value;
                        });
                      },
                      decoration: InputDecoration(
                        hintText:
                            'Search inside ${widget.category.label}...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                tooltip: 'Clear search',
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _query = '';
                                  });
                                },
                                icon: const Icon(Icons.close_rounded),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (records.isEmpty)
                      EmptyState(
                        icon: widget.category.icon,
                        title: _query.isNotEmpty
                            ? 'No matches in ${widget.category.label}'
                            : 'No ${widget.category.label.toLowerCase()} records yet',
                        message: _query.isNotEmpty
                            ? 'Try clearing your search term.'
                            : widget.category.description,
                        actionLabel:
                            _query.isNotEmpty ? 'Clear search' : 'Add record',
                        onAction: () {
                          if (_query.isNotEmpty) {
                            _searchController.clear();
                            setState(() {
                              _query = '';
                            });
                          } else {
                            widget.onAddRecord();
                          }
                        },
                      )
                    else
                      ResponsiveCardGrid(
                        minItemWidth: 340,
                        maxColumns: 2,
                        spacing: AppSpacing.md,
                        children: records
                            .map(
                              (record) => RecordCard(
                                key: ValueKey<String>(
                                  'category-record-${record.id}',
                                ),
                                record: record,
                                onTap: () {
                                  Navigator.of(context).push<void>(
                                    MaterialPageRoute<void>(
                                      builder: (context) => RecordDetailScreen(
                                        controller: widget.controller,
                                        recordId: record.id,
                                      ),
                                    ),
                                  );
                                },
                                onTogglePin: () =>
                                    widget.controller.togglePin(record.id),
                              ),
                            )
                            .toList(),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

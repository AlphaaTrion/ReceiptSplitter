import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/history_provider.dart';
import '../providers/settings_provider.dart';
import '../models/split_history.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  Duration? _timePeriod;
  String? _groupFilter;

  static const Map<String, Duration?> _timePeriods = {
    'All': null,
    'Week': Duration(days: 7),
    'Month': Duration(days: 30),
    '3M': Duration(days: 90),
    '6M': Duration(days: 180),
    'Year': Duration(days: 365),
  };

  @override
  Widget build(BuildContext context) {
    final historyProvider = context.watch<HistoryProvider>();
    final cs = context.watch<SettingsProvider>().currencySymbol;
    final filtered = historyProvider.getFiltered(
      timePeriod: _timePeriod,
      groupName: _groupFilter,
    );
    final allGroups = historyProvider.allGroupNames;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Split History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.people),
            onPressed: () => Navigator.pushNamed(context, '/person_totals'),
            tooltip: 'Person Totals',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Time period filter
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: _timePeriods.entries.map((entry) {
                final isSelected = _timePeriod == entry.value &&
                    (entry.value != null || _timePeriod == null && entry.key == 'All');
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(entry.key),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _timePeriod = entry.value),
                  ),
                );
              }).toList(),
            ),
          ),
          // Group filter
          if (allGroups.length > 1)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: const Text('All Groups'),
                      selected: _groupFilter == null,
                      onSelected: (_) => setState(() => _groupFilter = null),
                    ),
                  ),
                  ...allGroups.map((group) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(group),
                          selected: _groupFilter == group,
                          onSelected: (_) => setState(() => _groupFilter = group),
                        ),
                      )),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('No split history yet.'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final entry = filtered[index];
                      return _HistoryCard(
                        entry: entry,
                        currencySymbol: cs,
                        onTap: () => Navigator.pushNamed(context, '/history_detail',
                            arguments: entry),
                        onDelete: () {
                          historyProvider.deleteHistory(entry.id!);
                        },
                      );
                    },
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final SplitHistory entry;
  final String currencySymbol;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _HistoryCard({
    required this.entry,
    required this.currencySymbol,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final date = DateTime.fromMillisecondsSinceEpoch(entry.timestamp);
    final dateStr = DateFormat('MMM d, y h:mm a').format(date);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              if (entry.receiptImagePath != null &&
                  File(entry.receiptImagePath!).existsSync())
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    File(entry.receiptImagePath!),
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                  ),
                )
              else
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.receipt, size: 24),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.groupName,
                        style: Theme.of(context).textTheme.titleMedium),
                    Text(dateStr,
                        style: Theme.of(context).textTheme.bodySmall),
                    Text('${entry.members.length} people',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('$currencySymbol${entry.total.toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          )),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: onDelete,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

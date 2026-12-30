import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/history_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/group_split_provider.dart';
import '../providers/settings_provider.dart';
import '../models/split_history.dart';
import '../models/group_split.dart';
import '../models/group_split_transaction.dart';
import '../widgets/motion_widgets.dart';
import '../widgets/animated_charts.dart';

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

  void _showAddToGroupSplit(BuildContext context, SplitHistory entry) {
    final groupSplitProvider = context.read<GroupSplitProvider>();
    groupSplitProvider.loadGroupSplits().then((_) {
      if (!context.mounted) return;
      final groupSplits = groupSplitProvider.groupSplits;
      if (groupSplits.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No group splits yet. Create one from the Group Splits page first.')),
        );
        return;
      }
      showModalBottomSheet(
        context: context,
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Add to Group Split',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              ),
              ...groupSplits.map((gs) {
                final profile = context.read<ProfileProvider>().profiles
                    .where((p) => p.id == gs.profileId).firstOrNull;
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                    child: Icon(Icons.group_work, color: Theme.of(context).colorScheme.primary),
                  ),
                  title: Text(gs.name),
                  subtitle: Text(profile?.name ?? 'Unknown profile'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _addHistoryToGroupSplit(context, entry, gs);
                  },
                );
              }),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    });
  }

  void _addHistoryToGroupSplit(BuildContext context, SplitHistory entry, GroupSplit groupSplit) async {
    final groupSplitProvider = context.read<GroupSplitProvider>();
    final profile = context.read<ProfileProvider>().profiles
        .where((p) => p.id == groupSplit.profileId).firstOrNull;
    final members = profile?.members ?? entry.members;
    final payer = members.isNotEmpty ? members.first : entry.members.first;

    final shares = <GroupSplitTransactionShare>[];
    for (final m in members) {
      final owed = entry.personTotals[m] ?? 0;
      shares.add(GroupSplitTransactionShare(
        transactionId: 0,
        personName: m,
        owedAmount: owed,
        paidAmount: m == payer ? entry.total : 0,
      ));
    }

    final transaction = GroupSplitTransaction(
      groupSplitId: groupSplit.id!,
      description: entry.groupName,
      totalAmount: entry.total,
      payerPersonName: payer,
      sourceType: TransactionSourceType.receipt,
      sourceId: entry.id,
      shares: shares,
    );

    await groupSplitProvider.addTransaction(transaction);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Added to "${groupSplit.name}"!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final historyProvider = context.watch<HistoryProvider>();
    final settings = context.watch<SettingsProvider>();
    final cs = settings.currencySymbol;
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
                : Builder(
                    builder: (context) {
                      final chronological = List.of(filtered)
                        ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
                      final trendPoints = chronological
                          .map((h) => TrendPoint(
                                label: DateFormat.MMMd().format(
                                  DateTime.fromMillisecondsSinceEpoch(h.timestamp),
                                ),
                                value: h.total,
                              ))
                          .toList();
                      final showChart = trendPoints.length >= 2;
                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: filtered.length + (showChart ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (showChart && index == 0) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: StaggeredFadeSlide(
                                index: 0,
                                child: AnimatedAreaTrendChart(
                                  points: trendPoints,
                                  currencySymbol: cs,
                                  title: 'Recent Spending',
                                  subtitle: '${filtered.length} splits',
                                  height: 140,
                                ),
                              ),
                            );
                          }
                          final itemIdx = showChart ? index - 1 : index;
                          final entry = filtered[itemIdx];
                          final settledCount = entry.id == null
                              ? 0
                              : entry.members
                                  .where((m) =>
                                      settings.isHistoryPersonSettled(entry.id!, m))
                                  .length;
                          final isAllSettled = entry.members.isNotEmpty &&
                              settledCount == entry.members.length;
                          return StaggeredFadeSlide(
                            index: index,
                            child: _HistoryCard(
                              entry: entry,
                              currencySymbol: cs,
                              settledCount: settledCount,
                              isAllSettled: isAllSettled,
                              onTap: () => Navigator.pushNamed(context, '/history_detail',
                                  arguments: entry),
                              onDelete: () {
                                historyProvider.deleteHistory(entry.id!);
                              },
                              onAddToGroupSplit: () => _showAddToGroupSplit(context, entry),
                            ),
                          );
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
  final int settledCount;
  final bool isAllSettled;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback onAddToGroupSplit;

  const _HistoryCard({
    required this.entry,
    required this.currencySymbol,
    required this.settledCount,
    required this.isAllSettled,
    required this.onTap,
    required this.onDelete,
    required this.onAddToGroupSplit,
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
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            entry.groupName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (isAllSettled) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.green.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_circle,
                                    size: 12, color: Colors.green),
                                SizedBox(width: 3),
                                Text(
                                  'Settled',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.green,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else if (settledCount > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer
                                  .withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$settledCount/${entry.members.length} settled',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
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
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.group_work_outlined, size: 20),
                        onPressed: onAddToGroupSplit,
                        tooltip: 'Add to Group Split',
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20),
                        onPressed: onDelete,
                      ),
                    ],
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

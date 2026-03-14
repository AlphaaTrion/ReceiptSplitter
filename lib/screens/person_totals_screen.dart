import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/history_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/person_avatar.dart';

class PersonTotalsScreen extends StatefulWidget {
  const PersonTotalsScreen({super.key});

  @override
  State<PersonTotalsScreen> createState() => _PersonTotalsScreenState();
}

class _PersonTotalsScreenState extends State<PersonTotalsScreen> {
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
    final personTotals = historyProvider.getPersonTotals(
      timePeriod: _timePeriod,
      groupName: _groupFilter,
    );
    final allGroups = historyProvider.allGroupNames;
    final filtered = historyProvider.getFiltered(
      timePeriod: _timePeriod,
      groupName: _groupFilter,
    );

    // Sort by total descending
    final sorted = personTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxTotal = sorted.isNotEmpty ? sorted.first.value : 1.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Person Totals')),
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
          // Summary card
          if (sorted.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _statColumn(context, '${filtered.length}', 'Splits'),
                      _statColumn(context, '${sorted.length}', 'People'),
                      _statColumn(context,
                          '$cs${sorted.fold<double>(0, (s, e) => s + e.value).toStringAsFixed(2)}',
                          'Total Spent'),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: sorted.isEmpty
                ? const Center(child: Text('No data yet. Complete some splits first!'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: sorted.length,
                    itemBuilder: (context, index) {
                      final entry = sorted[index];
                      final splitCount = filtered
                          .where((h) => h.personTotals.containsKey(entry.key))
                          .length;
                      final avg = splitCount > 0 ? entry.value / splitCount : 0.0;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  PersonAvatar(name: entry.key, size: 44, fontSize: 18),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(entry.key,
                                            style: Theme.of(context).textTheme.titleMedium),
                                        Text('$splitCount splits | Avg: $cs${avg.toStringAsFixed(2)}',
                                            style: Theme.of(context).textTheme.bodySmall),
                                      ],
                                    ),
                                  ),
                                  Text('$cs${entry.value.toStringAsFixed(2)}',
                                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context).colorScheme.primary,
                                          )),
                                ],
                              ),
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value: entry.value / maxTotal,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statColumn(BuildContext context, String value, String label) {
    return Column(
      children: [
        Text(value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

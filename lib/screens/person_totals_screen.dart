import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/history_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/person_avatar.dart';
import '../widgets/motion_widgets.dart';
import '../widgets/animated_charts.dart';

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
    final grandTotal = sorted.fold<double>(0, (s, e) => s + e.value);

    // Build Ring Chart segments
    final ringSegments = List.generate(
      sorted.length,
      (i) => ChartSegment(
        label: sorted[i].key,
        value: sorted[i].value,
        color: ChartPalette.forIndex(i),
      ),
    );

    // Build chronological trend points for Area Chart
    final chronological = List.of(filtered)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    final trendPoints = chronological
        .map((h) => TrendPoint(
              label: DateFormat.MMMd()
                  .format(DateTime.fromMillisecondsSinceEpoch(h.timestamp)),
              value: h.total,
            ))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Person Totals')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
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
            if (sorted.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 80, horizontal: 24),
                child: Center(child: Text('No data yet. Complete some splits first!')),
              )
            else ...[
              // Hero KPI card
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: StaggeredFadeSlide(
                  index: 0,
                  child: GlowHeroCard(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _statColumn(
                          context,
                          AnimatedCountUp(
                            value: filtered.length.toDouble(),
                            decimals: 0,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          'Splits',
                        ),
                        _statColumn(
                          context,
                          AnimatedCountUp(
                            value: sorted.length.toDouble(),
                            decimals: 0,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          'People',
                        ),
                        _statColumn(
                          context,
                          AnimatedCountUp(
                            value: grandTotal,
                            prefix: cs,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                          ),
                          'Total Spent',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              // Ring chart: share by person
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: StaggeredFadeSlide(
                  index: 1,
                  child: AnimatedRingChart(
                    segments: ringSegments,
                    currencySymbol: cs,
                    title: 'Spending Share',
                    subtitle: 'Tap any slice or pill to inspect',
                  ),
                ),
              ),
              // Area chart: spending trend over time
              if (trendPoints.length >= 2) ...[
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: StaggeredFadeSlide(
                    index: 2,
                    child: AnimatedAreaTrendChart(
                      points: trendPoints,
                      currencySymbol: cs,
                      title: 'Spending Trend',
                      subtitle: '${trendPoints.length} splits in selected period',
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              // Per-person glowing bar cards
              ...List.generate(sorted.length, (index) {
                final entry = sorted[index];
                final barColor = ChartPalette.forIndex(index);
                final splitCount = filtered
                    .where((h) => h.personTotals.containsKey(entry.key))
                    .length;
                final avg = splitCount > 0 ? entry.value / splitCount : 0.0;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: StaggeredFadeSlide(
                    index: index + 3,
                    child: Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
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
                                      Text(
                                        entry.key,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(fontWeight: FontWeight.w600),
                                      ),
                                      Text(
                                        '$splitCount splits  •  Avg $cs${avg.toStringAsFixed(2)}',
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '$cs${entry.value.toStringAsFixed(2)}',
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: barColor,
                                      ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            AnimatedGlowBar(
                              fraction: maxTotal > 0 ? entry.value / maxTotal : 0,
                              color: barColor,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _statColumn(BuildContext context, Widget valueWidget, String label) {
    return Column(
      children: [
        valueWidget,
        const SizedBox(height: 2),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}

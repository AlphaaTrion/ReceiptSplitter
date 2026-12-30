import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/receipt_provider.dart';
import '../providers/settings_provider.dart';
import '../models/split_history.dart';
import '../models/receipt_item.dart';
import '../widgets/animated_charts.dart';
import '../widgets/motion_widgets.dart';
import '../widgets/person_avatar.dart';

class HistoryDetailScreen extends StatelessWidget {
  const HistoryDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final entry = ModalRoute.of(context)!.settings.arguments as SplitHistory;
    final cs = context.watch<SettingsProvider>().currencySymbol;
    final items = entry.itemsJson != null ? ReceiptItem.decodeList(entry.itemsJson!) : <ReceiptItem>[];
    final date = DateTime.fromMillisecondsSinceEpoch(entry.timestamp);

    return Scaffold(
      appBar: AppBar(
        title: Text(entry.groupName),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _shareSummary(context, entry, cs),
            tooltip: 'Share',
          ),
          IconButton(
            icon: const Icon(Icons.replay),
            onPressed: () => _reSplit(context, entry, items),
            tooltip: 'Re-split',
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Receipt image
            if (entry.receiptImagePath != null &&
                File(entry.receiptImagePath!).existsSync())
              Card(
                clipBehavior: Clip.antiAlias,
                child: GestureDetector(
                  onTap: () => _showFullImage(context, entry.receiptImagePath!),
                  child: Image.file(
                    File(entry.receiptImagePath!),
                    height: 200,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            const SizedBox(height: 12),

            // Date and group info
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Text('${date.month}/${date.day}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}',
                        style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      children: entry.members.map((m) => Chip(
                        avatar: PersonAvatar(name: m, size: 24, fontSize: 10),
                        label: Text(m),
                      )).toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Items list
            if (items.isNotEmpty) ...[
              Text('Items', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ...items.map((item) => Card(
                    margin: const EdgeInsets.only(bottom: 4),
                    child: ListTile(
                      dense: true,
                      title: Text(item.name),
                      subtitle: item.assignedPersons.isNotEmpty
                          ? Text(item.assignedPersons.join(', '))
                          : null,
                      trailing: Text('$cs${item.totalPrice.toStringAsFixed(2)}'),
                    ),
                  )),
              const SizedBox(height: 12),
            ],

            // Totals hero card
            StaggeredFadeSlide(
              index: 1,
              child: GlowHeroCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _row(context, 'Subtotal', '$cs${entry.subtotal.toStringAsFixed(2)}'),
                    _row(context, 'Tax', '$cs${entry.tax.toStringAsFixed(2)}'),
                    _row(context, 'Tip', '$cs${entry.tipAmount.toStringAsFixed(2)}'),
                    const Divider(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        AnimatedCountUp(
                          value: entry.total,
                          prefix: cs,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Animated breakdown ring chart
            if (entry.personTotals.length >= 2) ...[
              StaggeredFadeSlide(
                index: 2,
                child: AnimatedRingChart(
                  title: 'Split Breakdown',
                  subtitle: 'Tap a slice or pill to inspect',
                  currencySymbol: cs,
                  segments: entry.personTotals.entries
                      .toList()
                      .asMap()
                      .entries
                      .map((e) => ChartSegment(
                            label: e.value.key,
                            value: e.value.value,
                            color: ChartPalette.forIndex(e.key),
                          ))
                      .toList(),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Per person breakdown
            Builder(builder: (context) {
              final settings = context.watch<SettingsProvider>();
              final historyId = entry.id;
              final allSettled = historyId != null &&
                  entry.personTotals.isNotEmpty &&
                  entry.personTotals.keys.every(
                    (name) => settings.isHistoryPersonSettled(historyId, name),
                  );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Per Person',
                          style: Theme.of(context).textTheme.titleMedium),
                      if (allSettled)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle,
                                  size: 14, color: Color(0xFF059669)),
                              SizedBox(width: 4),
                              Text(
                                'All Settled',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF059669),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...entry.personTotals.entries
                      .toList()
                      .asMap()
                      .entries
                      .map((mapped) {
                    final idx = mapped.key;
                    final e = mapped.value;
                    final isSettled = historyId != null &&
                        settings.isHistoryPersonSettled(historyId, e.key);
                    return StaggeredFadeSlide(
                      index: idx + 3,
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                          leading:
                              PersonAvatar(name: e.key, size: 36, fontSize: 14),
                          title: Text(
                            e.key,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              decoration: isSettled
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          subtitle: historyId != null
                              ? Text(
                                  isSettled ? 'Settled' : 'Tap to mark settled',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isSettled
                                        ? const Color(0xFF059669)
                                        : Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                  ),
                                )
                              : null,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$cs${e.value.toStringAsFixed(2)}',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: isSettled
                                          ? const Color(0xFF059669)
                                          : null,
                                      decoration: isSettled
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                              ),
                              if (historyId != null) ...[
                                const SizedBox(width: 8),
                                Icon(
                                  isSettled
                                      ? Icons.check_circle
                                      : Icons.check_circle_outline,
                                  color: isSettled
                                      ? const Color(0xFF10B981)
                                      : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                ),
                              ],
                            ],
                          ),
                          onTap: historyId != null
                              ? () => settings.toggleHistoryPersonSettled(
                                    historyId,
                                    e.key,
                                  )
                              : null,
                        ),
                      ),
                    );
                  }),
                ],
              );
            }),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: bold ? Theme.of(context).textTheme.titleMedium : null),
          Text(value, style: bold ? Theme.of(context).textTheme.titleMedium : null),
        ],
      ),
    );
  }

  void _shareSummary(BuildContext context, SplitHistory entry, String cs) {
    final buffer = StringBuffer();
    buffer.writeln('Bill Split - ${entry.groupName}');
    buffer.writeln('=' * 30);
    buffer.writeln();
    for (final e in entry.personTotals.entries) {
      buffer.writeln('${e.key}: $cs${e.value.toStringAsFixed(2)}');
    }
    buffer.writeln();
    buffer.writeln('Subtotal: $cs${entry.subtotal.toStringAsFixed(2)}');
    buffer.writeln('Tax: $cs${entry.tax.toStringAsFixed(2)}');
    buffer.writeln('Tip: $cs${entry.tipAmount.toStringAsFixed(2)}');
    buffer.writeln('Total: $cs${entry.total.toStringAsFixed(2)}');
    Share.share(buffer.toString());
  }

  void _reSplit(BuildContext context, SplitHistory entry, List<ReceiptItem> items) {
    final receipt = context.read<ReceiptProvider>();
    receipt.reset();
    receipt.setItems(items.map((i) => i.copyWith(assignedPersons: [])).toList());
    receipt.setTax(entry.tax);
    Navigator.pushNamedAndRemoveUntil(context, '/review_items', (route) => route.isFirst);
  }

  void _showFullImage(BuildContext context, String path) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Receipt Image')),
          body: InteractiveViewer(
            child: Center(child: Image.file(File(path))),
          ),
        ),
      ),
    );
  }
}

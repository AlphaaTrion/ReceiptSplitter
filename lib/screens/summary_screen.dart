import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/receipt_provider.dart';
import '../providers/history_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/settings_provider.dart';
import '../models/split_history.dart';
import '../models/profile.dart';
import '../models/receipt_item.dart';
import '../widgets/person_avatar.dart';

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  bool _saved = false;
  bool _profileSaved = false;

  void _saveToHistory() {
    final receipt = context.read<ReceiptProvider>();
    final splitResults = receipt.calculateSplit();
    final personTotals = <String, double>{};
    for (final entry in splitResults.entries) {
      personTotals[entry.key] = entry.value.total;
    }

    final history = SplitHistory(
      groupName: receipt.groupName,
      members: receipt.people,
      subtotal: receipt.subtotal,
      tax: receipt.tax,
      tipAmount: receipt.tipAmount,
      tipPercentage: receipt.tipPercentage,
      total: receipt.grandTotal,
      personTotals: personTotals,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      receiptImagePath: receipt.receiptImagePath,
      itemsJson: ReceiptItem.encodeList(receipt.items),
    );

    context.read<HistoryProvider>().addHistory(history);
    setState(() => _saved = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Split saved to history!')),
    );
  }

  void _saveAsProfile() {
    final receipt = context.read<ReceiptProvider>();
    showDialog(
      context: context,
      builder: (ctx) {
        final nameCtrl = TextEditingController(text: receipt.groupName);
        return AlertDialog(
          title: const Text('Save Group as Profile'),
          content: TextField(
            controller: nameCtrl,
            decoration: const InputDecoration(labelText: 'Profile Name'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isNotEmpty) {
                  context.read<ProfileProvider>().addProfile(
                    Profile(name: name, members: List.from(receipt.people)),
                  );
                  Navigator.pop(ctx);
                  setState(() => _profileSaved = true);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Profile "$name" saved!')),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  void _shareSummary() {
    final receipt = context.read<ReceiptProvider>();
    final cs = context.read<SettingsProvider>().currencySymbol;
    final splitResults = receipt.calculateSplit();

    final buffer = StringBuffer();
    buffer.writeln('Bill Split - ${receipt.groupName}');
    buffer.writeln('=' * 30);
    buffer.writeln();
    for (final entry in splitResults.entries) {
      final r = entry.value;
      buffer.writeln('${entry.key}: $cs${r.total.toStringAsFixed(2)}');
      buffer.writeln('  Items: $cs${r.itemsTotal.toStringAsFixed(2)}');
      buffer.writeln('  Tax: $cs${r.taxShare.toStringAsFixed(2)}');
      buffer.writeln('  Tip: $cs${r.tipShare.toStringAsFixed(2)}');
      buffer.writeln();
    }
    buffer.writeln('Grand Total: $cs${receipt.grandTotal.toStringAsFixed(2)}');

    Share.share(buffer.toString());
  }

  @override
  Widget build(BuildContext context) {
    final receipt = context.watch<ReceiptProvider>();
    final cs = context.watch<SettingsProvider>().currencySymbol;
    final splitResults = receipt.calculateSplit();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Split Summary'),
        actions: [
          IconButton(icon: const Icon(Icons.share), onPressed: _shareSummary),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(receipt.groupName,
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text('$cs${receipt.grandTotal.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            )),
                    const SizedBox(height: 4),
                    Text(
                      'Subtotal: $cs${receipt.subtotal.toStringAsFixed(2)} + Tax: $cs${receipt.tax.toStringAsFixed(2)} + Tip: $cs${receipt.tipAmount.toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Per Person Breakdown',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...splitResults.entries.map((entry) {
              final r = entry.value;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      PersonAvatar(name: entry.key, size: 44, fontSize: 18),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(entry.key,
                                style: Theme.of(context).textTheme.titleMedium),
                            Text(
                              'Items: $cs${r.itemsTotal.toStringAsFixed(2)} | Tax: $cs${r.taxShare.toStringAsFixed(2)} | Tip: $cs${r.tipShare.toStringAsFixed(2)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text('$cs${r.total.toStringAsFixed(2)}',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              )),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 24),
            if (!_profileSaved)
              OutlinedButton.icon(
                onPressed: _saveAsProfile,
                icon: const Icon(Icons.save),
                label: const Text('Save Group as Profile'),
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _saved
                  ? () {
                      receipt.reset();
                      Navigator.popUntil(context, (route) => route.isFirst);
                    }
                  : () {
                      _saveToHistory();
                      receipt.reset();
                      Navigator.popUntil(context, (route) => route.isFirst);
                    },
              icon: Icon(_saved ? Icons.home : Icons.check),
                label: Text(_saved ? 'Back to Home' : 'Save & New Split'),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

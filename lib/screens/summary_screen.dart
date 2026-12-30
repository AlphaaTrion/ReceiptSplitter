import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/receipt_provider.dart';
import '../providers/history_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/group_split_provider.dart';
import '../providers/settings_provider.dart';
import '../models/split_history.dart';
import '../models/profile.dart';
import '../models/receipt_item.dart';
import '../models/group_split.dart';
import '../models/group_split_transaction.dart';
import '../widgets/person_avatar.dart';
import '../widgets/motion_widgets.dart';
import '../widgets/animated_charts.dart';
import '../widgets/payment_sheet.dart';

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  bool _saved = false;
  int? _savedHistoryId;
  bool _profileSaved = false;
  bool _addedToGroupSplit = false;
  // Couples mode: maps a merged person to the list of people they include
  final Map<String, List<String>> _mergedGroups = {};
  final Set<String> _settledKeys = {};

  Future<void> _saveToHistory() async {
    final receipt = context.read<ReceiptProvider>();
    final historyProvider = context.read<HistoryProvider>();
    final settings = context.read<SettingsProvider>();
    final messenger = ScaffoldMessenger.of(context);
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

    final id = await historyProvider.addHistory(history);
    if (_settledKeys.isNotEmpty) {
      await settings.setHistorySettledPeople(id, _settledKeys);
    }
    if (!mounted) return;
    setState(() {
      _saved = true;
      _savedHistoryId = id;
    });
    messenger.showSnackBar(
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

  void _showAddToGroupSplit() {
    final receipt = context.read<ReceiptProvider>();
    final groupSplitProvider = context.read<GroupSplitProvider>();

    groupSplitProvider.loadGroupSplits().then((_) {
      if (!mounted) return;
      final groupSplits = groupSplitProvider.groupSplits;

      if (groupSplits.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No group splits yet. Create one from the Group Splits page first.'),
          ),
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
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold)),
              ),
              ...groupSplits.map((gs) {
                final profile = context
                    .read<ProfileProvider>()
                    .profiles
                    .where((p) => p.id == gs.profileId)
                    .firstOrNull;
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        Theme.of(context).colorScheme.primaryContainer,
                    child: Icon(Icons.group_work,
                        color: Theme.of(context).colorScheme.primary),
                  ),
                  title: Text(gs.name),
                  subtitle: Text(profile?.name ?? 'Unknown profile'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _addToGroupSplit(gs);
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

  void _addToGroupSplit(GroupSplit groupSplit) async {
    final receipt = context.read<ReceiptProvider>();
    final splitResults = receipt.calculateSplit();
    final payer = receipt.payer ?? receipt.people.first;

    // First save to history to get the source ID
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

    final historyId = await context.read<HistoryProvider>().addHistory(history);
    setState(() => _saved = true);

    // Create shares from the split results
    final shares = <GroupSplitTransactionShare>[];
    for (final entry in splitResults.entries) {
      shares.add(GroupSplitTransactionShare(
        transactionId: 0,
        personName: entry.key,
        owedAmount: entry.value.total,
        paidAmount: entry.key == payer ? receipt.grandTotal : 0,
      ));
    }

    final transaction = GroupSplitTransaction(
      groupSplitId: groupSplit.id!,
      description: receipt.groupName.isNotEmpty
          ? receipt.groupName
          : 'Receipt Split',
      totalAmount: receipt.grandTotal,
      payerPersonName: payer,
      sourceType: TransactionSourceType.receipt,
      sourceId: historyId,
      shares: shares,
    );

    await context.read<GroupSplitProvider>().addTransaction(transaction);

    if (!mounted) return;
    setState(() => _addedToGroupSplit = true);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Added to "${groupSplit.name}"!')),
    );

    // Navigate to the group split detail
    receipt.reset();
    Navigator.popUntil(context, (route) => route.isFirst);
    Navigator.pushNamed(context, '/group_splits');
    Navigator.pushNamed(context, '/group_split_detail',
        arguments: groupSplit.id);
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

  Map<String, SplitResult> _applyMerges(Map<String, SplitResult> original) {
    if (_mergedGroups.isEmpty) return original;

    final result = <String, SplitResult>{};
    final mergedPeople = <String>{};

    // Collect all people that are part of a merge
    for (final group in _mergedGroups.values) {
      mergedPeople.addAll(group);
    }

    // Add merged groups
    for (final entry in _mergedGroups.entries) {
      final mergedResult = SplitResult(personName: entry.key);
      for (final person in entry.value) {
        final personResult = original[person];
        if (personResult != null) {
          mergedResult.itemsTotal += personResult.itemsTotal;
          mergedResult.taxShare += personResult.taxShare;
          mergedResult.tipShare += personResult.tipShare;
          mergedResult.total += personResult.total;
        }
      }
      result[entry.key] = mergedResult;
    }

    // Add unmerged people
    for (final entry in original.entries) {
      if (!mergedPeople.contains(entry.key)) {
        result[entry.key] = entry.value;
      }
    }

    return result;
  }

  void _showMergeDialog(BuildContext context, ReceiptProvider receipt) {
    final people = receipt.people;
    // Track which people are selected for a new merge
    final selected = <String>{};

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Couples Mode'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Select 2+ people to combine their totals:'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: people.map((person) {
                    final isInExistingMerge = _mergedGroups.values
                        .any((group) => group.contains(person));
                    return FilterChip(
                      label: Text(person),
                      selected: selected.contains(person),
                      onSelected: isInExistingMerge
                          ? null
                          : (val) {
                              setDialogState(() {
                                if (val) {
                                  selected.add(person);
                                } else {
                                  selected.remove(person);
                                }
                              });
                            },
                    );
                  }).toList(),
                ),
                if (_mergedGroups.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                  const Text('Current merges:'),
                  const SizedBox(height: 8),
                  ..._mergedGroups.entries.map((entry) => Row(
                        children: [
                          Expanded(
                            child: Text('${entry.key}: ${entry.value.join(' + ')}'),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () {
                              setDialogState(() {
                                _mergedGroups.remove(entry.key);
                              });
                              setState(() {});
                            },
                          ),
                        ],
                      )),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
            FilledButton(
              onPressed: selected.length >= 2
                  ? () {
                      final groupName = selected.join(' & ');
                      setState(() {
                        _mergedGroups[groupName] = selected.toList();
                      });
                      Navigator.pop(ctx);
                    }
                  : null,
              child: const Text('Merge Selected'),
            ),
          ],
        ),
      ),
    );
  }

  bool _isExistingProfile() {
    final receipt = context.read<ReceiptProvider>();
    final profiles = context.read<ProfileProvider>().profiles;
    // Check if the current group name matches an existing profile name
    return profiles.any((p) =>
        p.name == receipt.groupName &&
        p.members.length == receipt.people.length &&
        p.members.every((m) => receipt.people.contains(m)));
  }

  @override
  Widget build(BuildContext context) {
    final receipt = context.watch<ReceiptProvider>();
    final cs = context.watch<SettingsProvider>().currencySymbol;
    final splitResults = receipt.calculateSplit();
    final isExistingProfile = _isExistingProfile();

    // Apply merges to split results
    final displayResults = _applyMerges(splitResults);
    final displayEntries = displayResults.entries.toList();
    final maxPersonTotal = displayEntries.isNotEmpty
        ? displayEntries.map((e) => e.value.total).reduce((a, b) => a > b ? a : b)
        : 1.0;
    final ringSegments = List.generate(
      displayEntries.length,
      (i) => ChartSegment(
        label: displayEntries[i].key,
        value: displayEntries[i].value.total,
        color: ChartPalette.forIndex(i),
      ),
    );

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
              StaggeredFadeSlide(
                index: 0,
                child: GlowHeroCard(
                  child: Column(
                    children: [
                      Text(
                        receipt.groupName,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 6),
                      AnimatedCountUp(
                        value: receipt.grandTotal,
                        prefix: cs,
                        style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              letterSpacing: -0.5,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Subtotal $cs${receipt.subtotal.toStringAsFixed(2)}  •  Tax $cs${receipt.tax.toStringAsFixed(2)}  •  Tip $cs${receipt.tipAmount.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              if (ringSegments.length >= 2) ...[
                const SizedBox(height: 14),
                StaggeredFadeSlide(
                  index: 1,
                  child: AnimatedRingChart(
                    segments: ringSegments,
                    currencySymbol: cs,
                    title: 'Split Breakdown',
                    subtitle: 'Tap a slice to see exact share',
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Per Person Breakdown',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  TextButton.icon(
                    onPressed: () => _showMergeDialog(context, receipt),
                    icon: const Icon(Icons.group, size: 18),
                    label: Text(_mergedGroups.isEmpty ? 'Couples Mode' : 'Edit Merges'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...List.generate(displayEntries.length, (i) {
                final entry = displayEntries[i];
                final r = entry.value;
                final isMerged = _mergedGroups.containsKey(entry.key);
                final cardMembers = isMerged ? _mergedGroups[entry.key]! : [entry.key];
                final isSettled = cardMembers.every(_settledKeys.contains);
                final payer = receipt.payer;
                final reimburseAmount = cardMembers
                    .where((m) => m != payer && !_settledKeys.contains(m))
                    .fold<double>(
                      0.0,
                      (sum, m) => sum + (splitResults[m]?.total ?? 0.0),
                    );
                final canPayPayer = payer != null &&
                    payer != entry.key &&
                    reimburseAmount > 0.005;
                final barColor = isSettled
                    ? const Color(0xFF10B981)
                    : ChartPalette.forIndex(i);
                return StaggeredFadeSlide(
                  index: i + 2,
                  child: Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              PersonAvatar(
                                  name: entry.key, size: 44, fontSize: isMerged ? 10 : 18),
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
                                      'Items $cs${r.itemsTotal.toStringAsFixed(2)}  •  Tax $cs${r.taxShare.toStringAsFixed(2)}  •  Tip $cs${r.tipShare.toStringAsFixed(2)}',
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                    if (isMerged)
                                      Text(
                                        'Combined: ${_mergedGroups[entry.key]!.join(' + ')}',
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              color: Theme.of(context).colorScheme.primary,
                                            ),
                                      ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '$cs${r.total.toStringAsFixed(2)}',
                                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: barColor,
                                          decoration: isSettled
                                              ? TextDecoration.lineThrough
                                              : null,
                                        ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      alignment: WrapAlignment.end,
                                      children: [
                                        InkWell(
                                          borderRadius: BorderRadius.circular(16),
                                          onTap: () {
                                            setState(() {
                                              if (isSettled) {
                                                _settledKeys.removeAll(cardMembers);
                                              } else {
                                                _settledKeys.addAll(cardMembers);
                                              }
                                            });
                                            if (_savedHistoryId != null) {
                                              context
                                                  .read<SettingsProvider>()
                                                  .setHistorySettledPeople(
                                                    _savedHistoryId!,
                                                    _settledKeys,
                                                  );
                                            }
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: isSettled
                                                  ? const Color(0xFF10B981)
                                                      .withValues(alpha: 0.15)
                                                  : Theme.of(context)
                                                      .colorScheme
                                                      .surfaceContainerHighest,
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              border: isSettled
                                                  ? Border.all(
                                                      color: const Color(0xFF10B981))
                                                  : null,
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  isSettled
                                                      ? Icons.check_circle
                                                      : Icons.check_circle_outline,
                                                  size: 14,
                                                  color: isSettled
                                                      ? const Color(0xFF059669)
                                                      : Theme.of(context)
                                                          .colorScheme
                                                          .onSurfaceVariant,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  isSettled ? 'Settled' : 'Settle',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: isSettled
                                                        ? const Color(0xFF059669)
                                                        : Theme.of(context)
                                                            .colorScheme
                                                            .onSurfaceVariant,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        if (canPayPayer && !isSettled)
                                          FilledButton.tonal(
                                            style: FilledButton.styleFrom(
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 10, vertical: 4),
                                              minimumSize: Size.zero,
                                              tapTargetSize:
                                                  MaterialTapTargetSize.shrinkWrap,
                                            ),
                                            onPressed: () => showPaymentSheet(
                                              context: context,
                                              recipientName: payer,
                                              amount: reimburseAmount,
                                              currencySymbol: cs,
                                              memo: receipt.groupName,
                                            ),
                                            child: Text(
                                              'Pay $payer',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          AnimatedGlowBar(
                            fraction: maxPersonTotal > 0 ? r.total / maxPersonTotal : 0,
                            color: barColor,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            const SizedBox(height: 24),
            if (!_addedToGroupSplit)
              OutlinedButton.icon(
                onPressed: _showAddToGroupSplit,
                icon: const Icon(Icons.group_work),
                label: const Text('Add to Group Split'),
              ),
            const SizedBox(height: 8),
            if (!_profileSaved && !isExistingProfile)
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
              icon: Icon(_saved ? Icons.home : Icons.save),
              label: Text(_saved ? 'Back to Home' : 'Save'),
            ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

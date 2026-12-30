import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import '../providers/group_split_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/receipt_provider.dart';
import '../providers/history_provider.dart';
import '../models/group_split.dart';
import '../models/group_split_transaction.dart';
import '../models/split_history.dart';
import '../services/group_split_service.dart';
import '../services/group_split_share_service.dart';
import '../widgets/person_avatar.dart';
import '../widgets/motion_widgets.dart';
import '../widgets/animated_charts.dart';
import '../widgets/payment_sheet.dart';

class GroupSplitDetailScreen extends StatefulWidget {
  const GroupSplitDetailScreen({super.key});

  @override
  State<GroupSplitDetailScreen> createState() => _GroupSplitDetailScreenState();
}

class _GroupSplitDetailScreenState extends State<GroupSplitDetailScreen> {
  int? _groupSplitId;
  final Set<String> _settlingKeys = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is int && _groupSplitId != args) {
      _groupSplitId = args;
      context.read<GroupSplitProvider>().loadTransactions(args);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GroupSplitProvider>();
    final settings = context.watch<SettingsProvider>();
    final cs = settings.currencySymbol;
    final groupSplit = provider.currentGroupSplit;
    final transactions = provider.currentTransactions;

    if (groupSplit == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Group Split')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final profile = context
        .watch<ProfileProvider>()
        .profiles
        .where((p) => p.id == groupSplit.profileId)
        .firstOrNull;
    final members = profile?.members ?? [];

    final rawMerges = groupSplit.id != null
        ? settings.getGroupSplitMerges(groupSplit.id!)
        : const <String, List<String>>{};
    // Keep only merges whose members still exist in this group split
    final mergedGroups = <String, List<String>>{};
    for (final entry in rawMerges.entries) {
      final valid = entry.value.where(members.contains).toList();
      if (valid.length >= 2) {
        mergedGroups[entry.key] = valid;
      }
    }

    final rawBalances = provider.getBalances();
    final balances = mergedGroups.isEmpty
        ? rawBalances
        : GroupSplitService.applyMerges(rawBalances, members, mergedGroups);
    final displayMembers = mergedGroups.isEmpty
        ? members
        : balances.keys.toList();
    final settlements = GroupSplitService.getSettlementPlanFromBalances(balances);
    final allSettled = transactions.isNotEmpty &&
        GroupSplitService.isAllSettledFromBalances(balances);
    final expenseTxns = transactions.where((t) => !t.isSettlement).toList();
    final settledCount = transactions.length - expenseTxns.length;
    final totalGroupSpend = expenseTxns.fold<double>(0, (s, t) => s + t.totalAmount);
    final balanceEntries = displayMembers
        .map((m) => BalanceBarEntry(
              name: m,
              netBalance: balances[m]?.netBalance ?? 0.0,
            ))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(groupSplit.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _showShareExportOptions(context, groupSplit, transactions, members, profile?.name ?? 'Unknown', cs, mergedGroups),
            tooltip: 'Share / Export',
          ),
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              Navigator.pushNamed(context, '/group_split_create',
                  arguments: groupSplit);
            },
            tooltip: 'Edit',
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header card
              StaggeredFadeSlide(
                index: 0,
                child: GlowHeroCard(
                  child: Column(
                    children: [
                      Text(
                        groupSplit.name,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      if (profile != null)
                        Text(
                          'Profile: ${profile.name}  •  ${members.length} members',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      if (allSettled) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.green.withValues(alpha: 0.35),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle,
                                  size: 15, color: Colors.green),
                              SizedBox(width: 5),
                              Text(
                                'All Settled',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        'Total Spend',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              letterSpacing: 0.4,
                            ),
                      ),
                      AnimatedCountUp(
                        value: totalGroupSpend,
                        prefix: cs,
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: allSettled
                                  ? Colors.green
                                  : Theme.of(context).colorScheme.primary,
                            ),
                      ),
                      Text(
                        '${expenseTxns.length} ${expenseTxns.length == 1 ? 'expense' : 'expenses'} tracked${settledCount > 0 ? '  •  $settledCount settled' : ''}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        alignment: WrapAlignment.center,
                        children: members.map((m) {
                          return Chip(
                            avatar: PersonAvatar(name: m, size: 24, fontSize: 10),
                            label: Text(m),
                            visualDensity: VisualDensity.compact,
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Diverging Balance Chart
              if (transactions.isNotEmpty && balanceEntries.isNotEmpty) ...[
                StaggeredFadeSlide(
                  index: 1,
                  child: AnimatedBalanceDivergingChart(
                    entries: balanceEntries,
                    currencySymbol: cs,
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Balances section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Balances',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  if (groupSplit.id != null &&
                      (members.length >= 3 || mergedGroups.isNotEmpty))
                    TextButton.icon(
                      onPressed: () => _showCouplesDialog(
                        context,
                        groupSplit.id!,
                        members,
                        mergedGroups,
                      ),
                      icon: const Icon(Icons.people, size: 18),
                      label: Text(
                        mergedGroups.isEmpty
                            ? 'Couples Mode'
                            : 'Couples (${mergedGroups.length})',
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (transactions.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(Icons.receipt_long_outlined,
                            size: 48,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant
                                .withOpacity(0.5)),
                        const SizedBox(height: 8),
                        const Text('No expenses yet'),
                        const SizedBox(height: 4),
                        Text(
                          'Add a transaction or add from a receipt split.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...displayMembers.map((member) {
                  final isMerged = mergedGroups.containsKey(member);
                  final balance = balances[member];
                  final net = balance?.netBalance ?? 0;
                  final paid = balance?.totalPaid ?? 0;
                  final owed = balance?.totalOwed ?? 0;
                  final isPositive = net > 0.005;
                  final isNegative = net < -0.005;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          PersonAvatar(
                              name: member,
                              size: 40,
                              fontSize: isMerged ? 11 : 16),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(member,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.bold)),
                                Text(
                                  'Paid: $cs${paid.toStringAsFixed(2)} | Share: $cs${owed.toStringAsFixed(2)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                if (isMerged)
                                  Text(
                                    'Combined: ${mergedGroups[member]!.join(' + ')}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                        ),
                                  ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${isPositive ? '+' : ''}$cs${net.toStringAsFixed(2)}',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: isPositive
                                          ? Colors.green
                                          : isNegative
                                              ? Colors.red
                                              : null,
                                    ),
                              ),
                              if (!isPositive && !isNegative)
                                Container(
                                  margin: const EdgeInsets.only(top: 2),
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
                                )
                              else
                                Text(
                                  isPositive ? 'is owed' : 'owes',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),

              // Who Owes Who / All Settled section
              if (settlements.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Who Owes Who',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Card(
                  color: Theme.of(context).colorScheme.tertiaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: settlements.map((s) {
                        final settleKey =
                            '${s.fromPerson}->${s.toPerson}:${s.amount.toStringAsFixed(2)}';
                        final isSettling = _settlingKeys.contains(settleKey);
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  PersonAvatar(
                                      name: s.fromPerson, size: 32, fontSize: 12),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: RichText(
                                      text: TextSpan(
                                        style: Theme.of(context).textTheme.bodyMedium,
                                        children: [
                                          TextSpan(
                                              text: s.fromPerson,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold)),
                                          const TextSpan(text: ' pays '),
                                          TextSpan(
                                              text: s.toPerson,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold)),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Text('$cs${s.amount.toStringAsFixed(2)}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(fontWeight: FontWeight.bold)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF059669),
                                      side: const BorderSide(color: Color(0xFF10B981)),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    icon: const Icon(Icons.check_circle_outline, size: 16),
                                    label: const Text('Mark Settled',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12)),
                                    onPressed: isSettling
                                        ? null
                                        : () async {
                                            setState(() =>
                                                _settlingKeys.add(settleKey));
                                            try {
                                              final messenger =
                                                  ScaffoldMessenger.of(context);
                                              final fromMember =
                                                  mergedGroups[s.fromPerson]
                                                          ?.first ??
                                                      s.fromPerson;
                                              final toMember =
                                                  mergedGroups[s.toPerson]
                                                          ?.first ??
                                                      s.toPerson;
                                              final insertedId = await provider
                                                  .recordSettlement(
                                                groupSplitId: groupSplit.id!,
                                                fromPerson: fromMember,
                                                toPerson: toMember,
                                                amount: s.amount,
                                              );
                                              if (!mounted) return;
                                              messenger.clearSnackBars();
                                              messenger.showSnackBar(
                                                SnackBar(
                                                  behavior:
                                                      SnackBarBehavior.floating,
                                                  duration: const Duration(
                                                      seconds: 6),
                                                  content: Text(
                                                    'Marked ${s.fromPerson} → ${s.toPerson} ($cs${s.amount.toStringAsFixed(2)}) as settled',
                                                  ),
                                                  action: SnackBarAction(
                                                    label: 'Undo',
                                                    onPressed: () {
                                                      provider
                                                          .deleteTransaction(
                                                        insertedId,
                                                        groupSplit.id!,
                                                      );
                                                    },
                                                  ),
                                                ),
                                              );
                                            } finally {
                                              if (mounted) {
                                                setState(() => _settlingKeys
                                                    .remove(settleKey));
                                              }
                                            }
                                          },
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton.tonal(
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 6),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    onPressed: () => showPaymentSheet(
                                      context: context,
                                      recipientName:
                                          mergedGroups[s.toPerson]?.first ??
                                              s.toPerson,
                                      amount: s.amount,
                                      currencySymbol: cs,
                                      memo: groupSplit.name,
                                    ),
                                    child: const Text('Pay',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ] else if (allSettled) ...[
                const SizedBox(height: 16),
                Card(
                  color: const Color(0xFF10B981).withValues(alpha: 0.12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: const Color(0xFF10B981).withValues(alpha: 0.4),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle,
                            color: Color(0xFF10B981), size: 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'All Settled!',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF059669),
                                    ),
                              ),
                              Text(
                                'Everyone is square — no balances remaining.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              // Transactions section
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Transactions',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  Text('${transactions.length} total',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
              const SizedBox(height: 8),
              ...transactions.map((txn) {
                final dateStr = DateFormat.yMMMd()
                    .format(DateTime.fromMillisecondsSinceEpoch(txn.createdAt));
                final isReceipt =
                    txn.sourceType == TransactionSourceType.receipt;
                final isSettlement = txn.isSettlement;
                return Dismissible(
                  key: ValueKey('txn_${txn.id}_${txn.createdAt}'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.error,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'Delete',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.delete_outline, color: Colors.white),
                      ],
                    ),
                  ),
                  onDismissed: (_) {
                    if (txn.id != null) {
                      final deletedTxn = txn;
                      final messenger = ScaffoldMessenger.of(context);
                      provider.deleteTransaction(txn.id!, groupSplit.id!);
                      messenger.clearSnackBars();
                      messenger.showSnackBar(
                        SnackBar(
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 6),
                          content: Text('Deleted "${deletedTxn.description}"'),
                          action: SnackBarAction(
                            label: 'Undo',
                            onPressed: () {
                              provider.restoreTransaction(deletedTxn);
                            },
                          ),
                        ),
                      );
                    }
                  },
                  child: Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                isSettlement
                                    ? Icons.check_circle
                                    : isReceipt
                                        ? Icons.receipt_long
                                        : Icons.edit_note,
                                size: 20,
                                color: isSettlement
                                    ? const Color(0xFF10B981)
                                    : Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(txn.description,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(
                                            fontWeight: FontWeight.bold)),
                              ),
                              if (isSettlement) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  margin: const EdgeInsets.only(right: 8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF10B981)
                                        .withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Text(
                                    'SETTLED',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF059669),
                                    ),
                                  ),
                                ),
                              ],
                              Text('$cs${txn.totalAmount.toStringAsFixed(2)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: isSettlement
                                            ? const Color(0xFF059669)
                                            : null,
                                      )),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isSettlement
                                ? 'Settlement recorded  •  $dateStr  (swipe to undo)'
                                : 'Paid by ${txn.payerPersonName} | $dateStr',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (!isSettlement && txn.shares.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 4,
                              runSpacing: 2,
                              children: txn.shares.map((share) {
                                return Chip(
                                  avatar: PersonAvatar(
                                      name: share.personName,
                                      size: 20,
                                      fontSize: 8),
                                  label: Text(
                                      '${share.personName}: $cs${share.owedAmount.toStringAsFixed(2)}'),
                                  visualDensity: VisualDensity.compact,
                                  labelStyle:
                                      Theme.of(context).textTheme.bodySmall,
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }),

              const SizedBox(height: 80), // Space for FAB
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddOptions(context, groupSplit),
        icon: const Icon(Icons.add),
        label: const Text('Add Transaction'),
      ),
    );
  }

  void _showCouplesDialog(
    BuildContext context,
    int groupSplitId,
    List<String> members,
    Map<String, List<String>> currentMerges,
  ) {
    final settings = context.read<SettingsProvider>();
    final localMerges = currentMerges.map((k, v) => MapEntry(k, List<String>.from(v)));
    final selected = <String>{};

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Couples / Group Mode'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Select 2+ members to combine their balances:'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: members.map((person) {
                    final isInExistingMerge = localMerges.values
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
                if (localMerges.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                  const Text('Current merges:'),
                  const SizedBox(height: 8),
                  ...localMerges.entries.map((entry) => Row(
                        children: [
                          Expanded(
                            child: Text('${entry.key}: ${entry.value.join(' + ')}'),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () {
                              setDialogState(() {
                                localMerges.remove(entry.key);
                              });
                              settings.setGroupSplitMerges(
                                groupSplitId,
                                localMerges,
                              );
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
                      localMerges[groupName] = selected.toList();
                      settings.setGroupSplitMerges(groupSplitId, localMerges);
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

  void _showAddOptions(BuildContext context, GroupSplit groupSplit) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_note),
              title: const Text('Manual Entry'),
              subtitle: const Text('Add a transaction manually'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.pushNamed(context, '/group_split_add_transaction',
                    arguments: groupSplit.id);
              },
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long),
              title: const Text('From Receipt'),
              subtitle: const Text('Take or upload a photo of a receipt'),
              onTap: () {
                Navigator.pop(ctx);
                _showCameraOrGalleryPicker(context, groupSplit);
              },
            ),
            ListTile(
              leading: const Icon(Icons.history),
              title: const Text('From History'),
              subtitle: const Text('Add a past split to this group'),
              onTap: () {
                Navigator.pop(ctx);
                _showFromHistory(context, groupSplit);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showCameraOrGalleryPicker(BuildContext context, GroupSplit groupSplit) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take Photo'),
              onTap: () {
                Navigator.pop(ctx);
                _processImageForGroup(context, groupSplit, ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Upload from Gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _processImageForGroup(context, groupSplit, ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _processImageForGroup(BuildContext context, GroupSplit groupSplit, ImageSource source) async {
    final receiptProvider = context.read<ReceiptProvider>();
    receiptProvider.reset();
    await receiptProvider.processImage(source);
    if (!context.mounted) return;

    if (receiptProvider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(receiptProvider.errorMessage!)),
      );
    } else if (receiptProvider.items.isEmpty && receiptProvider.tax == 0 && receiptProvider.receiptImagePath != null) {
      // Unrecognized - show error dialog
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Receipt Not Recognized'),
          content: const Text('We could not extract items from this photo. What would you like to do?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _showCameraOrGalleryPicker(context, groupSplit);
              },
              child: const Text('Try Another Photo'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushNamed(context, '/group_split_add_transaction',
                    arguments: groupSplit.id);
              },
              child: const Text('Manual Entry'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
    } else {
      // Store the target group split ID so summary screen can pre-fill it
      // Navigate to the normal receipt flow; user can Add to Group Split from summary
      final profile = context
          .read<ProfileProvider>()
          .profiles
          .where((p) => p.id == groupSplit.profileId)
          .firstOrNull;
      if (profile != null) {
        receiptProvider.setPeople(profile.members);
        receiptProvider.setGroupName(profile.name);
      }
      Navigator.pushNamed(context, '/review_items');
    }
  }

  void _showFromHistory(BuildContext context, GroupSplit groupSplit) {
    final historyProvider = context.read<HistoryProvider>();
    final profile = context
        .read<ProfileProvider>()
        .profiles
        .where((p) => p.id == groupSplit.profileId)
        .firstOrNull;

    // Filter history for entries with the same group name as the profile
    final relatedHistory = profile != null
        ? historyProvider.history
            .where((h) => h.groupName == profile.name)
            .toList()
        : <SplitHistory>[];

    // If no related history, show full history
    final historyToShow = relatedHistory.isNotEmpty
        ? relatedHistory
        : historyProvider.history;
    final hasFilter = relatedHistory.isNotEmpty;

    if (historyToShow.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No split history found.')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollController) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hasFilter
                              ? 'History for ${profile!.name}'
                              : 'All Split History',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        if (hasFilter)
                          Text(
                            'Showing ${relatedHistory.length} matching splits',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: historyToShow.length,
                itemBuilder: (_, index) {
                  final entry = historyToShow[index];
                  final cs = context.read<SettingsProvider>().currencySymbol;
                  final date = DateTime.fromMillisecondsSinceEpoch(entry.timestamp);
                  final dateStr = DateFormat('MMM d, y').format(date);
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(entry.groupName),
                      subtitle: Text('$dateStr · ${entry.members.length} people'),
                      trailing: Text(
                        '$cs${entry.total.toStringAsFixed(2)}',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        _addHistoryToGroup(context, groupSplit, entry);
                      },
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

  void _addHistoryToGroup(BuildContext context, GroupSplit groupSplit, SplitHistory entry) async {
    final groupSplitProvider = context.read<GroupSplitProvider>();
    final profile = context
        .read<ProfileProvider>()
        .profiles
        .where((p) => p.id == groupSplit.profileId)
        .firstOrNull;
    final members = profile?.members ?? entry.members;

    // Build shares from history personTotals
    // We don't know who paid from history, so default to first member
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
      SnackBar(content: Text('Added "${entry.groupName}" to ${groupSplit.name}!')),
    );
  }

  void _showShareExportOptions(
    BuildContext context,
    GroupSplit groupSplit,
    List<GroupSplitTransaction> transactions,
    List<String> members,
    String profileName,
    String currencySymbol,
    Map<String, List<String>> mergedGroups,
  ) {
    final paymentHandles = context.read<SettingsProvider>().allPaymentHandles;
    final cs = Theme.of(context).colorScheme;

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Share & Export',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              TactileMotionCard(
                accentColor: const Color(0xFF10B981),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    await GroupSplitShareService.sharePdf(
                      groupSplit: groupSplit,
                      transactions: transactions,
                      members: members,
                      profileName: profileName,
                      currencySymbol: currencySymbol,
                      paymentHandles: paymentHandles,
                      mergedGroups: mergedGroups,
                    );
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error sharing PDF: $e')),
                    );
                  }
                },
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.picture_as_pdf,
                          color: Color(0xFF10B981)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Share PDF Report',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          Text(
                            'Branded summary with balance bars, settlements & ledger',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              TactileMotionCard(
                accentColor: const Color(0xFF06B6D4),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    await GroupSplitShareService.shareFormattedText(
                      groupSplit: groupSplit,
                      transactions: transactions,
                      members: members,
                      profileName: profileName,
                      currencySymbol: currencySymbol,
                      paymentHandles: paymentHandles,
                      mergedGroups: mergedGroups,
                    );
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error sharing summary: $e')),
                    );
                  }
                },
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFF06B6D4).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.chat_bubble_outline,
                          color: Color(0xFF06B6D4)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Share Chat Summary',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          Text(
                            'Clean formatted text for group chats with payment handles',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              TactileMotionCard(
                accentColor: const Color(0xFF8B5CF6),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    await GroupSplitShareService.exportGroupSplit(
                      groupSplit: groupSplit,
                      transactions: transactions,
                      members: members,
                      profileName: profileName,
                    );
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error exporting: $e')),
                    );
                  }
                },
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFF8B5CF6).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.upload_file,
                          color: Color(0xFF8B5CF6)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Export Backup (.billsplit)',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          Text(
                            'Shareable file another friend can import into Bill Split',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

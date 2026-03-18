import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/group_split_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/settings_provider.dart';
import '../models/group_split.dart';
import '../models/group_split_transaction.dart';
import '../services/group_split_service.dart';
import '../widgets/person_avatar.dart';

class GroupSplitDetailScreen extends StatefulWidget {
  const GroupSplitDetailScreen({super.key});

  @override
  State<GroupSplitDetailScreen> createState() => _GroupSplitDetailScreenState();
}

class _GroupSplitDetailScreenState extends State<GroupSplitDetailScreen> {
  int? _groupSplitId;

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
    final cs = context.watch<SettingsProvider>().currencySymbol;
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

    final balances = provider.getBalances();
    final settlements = provider.getSettlementPlan();

    return Scaffold(
      appBar: AppBar(
        title: Text(groupSplit.name),
        actions: [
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
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(groupSplit.name,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      if (profile != null)
                        Text('Profile: ${profile.name}',
                            style: Theme.of(context).textTheme.bodyMedium),
                      Text('${members.length} members',
                          style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 8),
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

              // Balances section
              Text('Balances',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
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
                ...members.map((member) {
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
                          PersonAvatar(name: member, size: 40, fontSize: 16),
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
                                  'Paid: $cs${paid.toStringAsFixed(2)} | Owes: $cs${owed.toStringAsFixed(2)}',
                                  style: Theme.of(context).textTheme.bodySmall,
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
                              Text(
                                isPositive
                                    ? 'is owed'
                                    : isNegative
                                        ? 'owes'
                                        : 'settled',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),

              // Who Owes Who section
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
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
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
                        );
                      }).toList(),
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
                return Dismissible(
                  key: ValueKey(txn.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 16),
                    color: Theme.of(context).colorScheme.error,
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (_) {
                    if (txn.id != null) {
                      provider.deleteTransaction(txn.id!, groupSplit.id!);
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
                                isReceipt
                                    ? Icons.receipt_long
                                    : Icons.edit_note,
                                size: 20,
                                color: Theme.of(context).colorScheme.primary,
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
                              Text('$cs${txn.totalAmount.toStringAsFixed(2)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Paid by ${txn.payerPersonName} | $dateStr',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (txn.shares.isNotEmpty) ...[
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
              subtitle: const Text('Split a receipt and add to this group'),
              onTap: () {
                Navigator.pop(ctx);
                // Navigate to home/receipt flow - user will add to group split from summary
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                        'Start a receipt split from the home screen, then use "Add to Group Split" on the summary page.'),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

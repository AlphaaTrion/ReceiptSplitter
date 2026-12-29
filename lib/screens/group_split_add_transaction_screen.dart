import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/group_split_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/settings_provider.dart';
import '../models/group_split_transaction.dart';
import '../widgets/motion_widgets.dart';
import '../widgets/person_avatar.dart';

class GroupSplitAddTransactionScreen extends StatefulWidget {
  const GroupSplitAddTransactionScreen({super.key});

  @override
  State<GroupSplitAddTransactionScreen> createState() =>
      _GroupSplitAddTransactionScreenState();
}

class _GroupSplitAddTransactionScreenState
    extends State<GroupSplitAddTransactionScreen> {
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  String? _selectedPayer;
  bool _splitEqually = true;
  final Map<String, TextEditingController> _shareControllers = {};
  List<String> _members = [];
  int? _groupSplitId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is int && _groupSplitId != args) {
      _groupSplitId = args;
      _loadMembers();
    }
  }

  void _loadMembers() {
    final provider = context.read<GroupSplitProvider>();
    final groupSplit = provider.currentGroupSplit;
    if (groupSplit != null) {
      final profile = context
          .read<ProfileProvider>()
          .profiles
          .where((p) => p.id == groupSplit.profileId)
          .firstOrNull;
      if (profile != null) {
        setState(() {
          _members = profile.members;
          for (final m in _members) {
            _shareControllers.putIfAbsent(m, () => TextEditingController());
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    for (final c in _shareControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.watch<SettingsProvider>().currencySymbol;
    final amount = double.tryParse(_amountController.text) ?? 0;
    final equalShare =
        _members.isNotEmpty ? amount / _members.length : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Transaction'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'e.g., "Dinner at restaurant"',
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _amountController,
                decoration: InputDecoration(
                  labelText: 'Total Amount',
                  prefixText: cs,
                  border: const OutlineInputBorder(),
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),

              // Who Paid
              Text('Who Paid?',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: _members.map((member) {
                  final isSelected = _selectedPayer == member;
                  return ChoiceChip(
                    avatar:
                        PersonAvatar(name: member, size: 24, fontSize: 10),
                    label: Text(member),
                    selected: isSelected,
                    onSelected: (_) =>
                        setState(() => _selectedPayer = member),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Split method
              Text('Split Method',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                      value: true, label: Text('Split Equally')),
                  ButtonSegment(
                      value: false, label: Text('Custom Amounts')),
                ],
                selected: {_splitEqually},
                onSelectionChanged: (val) =>
                    setState(() => _splitEqually = val.first),
              ),
              const SizedBox(height: 16),

              AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: _splitEqually
                    ? (amount > 0
                        ? GlowHeroCard(
                            key: const ValueKey('equal'),
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Each person pays: ',
                                      style: Theme.of(context).textTheme.titleSmall,
                                    ),
                                    AnimatedCountUp(
                                      value: equalShare,
                                      prefix: cs,
                                      duration: const Duration(milliseconds: 240),
                                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: _members.map((m) {
                                    return Chip(
                                      avatar: PersonAvatar(name: m, size: 20, fontSize: 8),
                                      label: Text('$m: $cs${equalShare.toStringAsFixed(2)}'),
                                      visualDensity: VisualDensity.compact,
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(key: ValueKey('equal-empty')))
                    : Column(
                        key: const ValueKey('custom'),
                        children: _members.map((member) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                PersonAvatar(name: member, size: 34, fontSize: 12),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    member,
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                ),
                                SizedBox(
                                  width: 124,
                                  child: TextField(
                                    controller: _shareControllers[member],
                                    decoration: InputDecoration(
                                      prefixText: cs,
                                      isDense: true,
                                    ),
                                    keyboardType:
                                        const TextInputType.numberWithOptions(decimal: true),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
              ),

              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _canSave() ? _save : null,
                icon: const Icon(Icons.check),
                label: const Text('Add Transaction'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  bool _canSave() {
    return _descriptionController.text.trim().isNotEmpty &&
        (double.tryParse(_amountController.text) ?? 0) > 0 &&
        _selectedPayer != null &&
        _groupSplitId != null;
  }

  void _save() async {
    final amount = double.parse(_amountController.text);
    final description = _descriptionController.text.trim();

    final shares = <GroupSplitTransactionShare>[];

    if (_splitEqually) {
      final equalShare = amount / _members.length;
      // Handle rounding: give the remainder to the last person
      double runningTotal = 0;
      for (int i = 0; i < _members.length; i++) {
        double share;
        if (i == _members.length - 1) {
          share = amount - runningTotal;
        } else {
          share = double.parse(equalShare.toStringAsFixed(2));
          runningTotal += share;
        }
        shares.add(GroupSplitTransactionShare(
          transactionId: 0, // Will be set by DB
          personName: _members[i],
          owedAmount: share,
          paidAmount: _members[i] == _selectedPayer ? amount : 0,
        ));
      }
    } else {
      for (final member in _members) {
        final shareAmount =
            double.tryParse(_shareControllers[member]?.text ?? '') ?? 0;
        if (shareAmount > 0) {
          shares.add(GroupSplitTransactionShare(
            transactionId: 0,
            personName: member,
            owedAmount: shareAmount,
            paidAmount: member == _selectedPayer ? amount : 0,
          ));
        }
      }
    }

    final transaction = GroupSplitTransaction(
      groupSplitId: _groupSplitId!,
      description: description,
      totalAmount: amount,
      payerPersonName: _selectedPayer!,
      sourceType: TransactionSourceType.manual,
      shares: shares,
    );

    await context.read<GroupSplitProvider>().addTransaction(transaction);
    if (!mounted) return;
    Navigator.pop(context);
  }
}

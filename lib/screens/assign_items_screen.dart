import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/receipt_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/person_avatar.dart';

class AssignItemsScreen extends StatelessWidget {
  const AssignItemsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final receipt = context.watch<ReceiptProvider>();
    final cs = context.watch<SettingsProvider>().currencySymbol;
    final payer = receipt.payer;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assign Items'),
        actions: [
          TextButton(
            onPressed: () => _assignAllToEveryone(receipt),
            child: const Text('Split All Evenly'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Who Paid section
            Card(
              color: Theme.of(context).colorScheme.secondaryContainer,
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Who Paid?',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: receipt.people.map((person) {
                        final isSelected = payer == person;
                        return ChoiceChip(
                          avatar: PersonAvatar(name: person, size: 24, fontSize: 10),
                          label: Text(person),
                          selected: isSelected,
                          onSelected: (_) => receipt.setPayer(person),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),

            ...receipt.items.asMap().entries.map((entry) {
              final index = entry.key;
              final item = entry.value;
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(item.name,
                                style: Theme.of(context).textTheme.titleMedium),
                          ),
                          Text('$cs${item.totalPrice.toStringAsFixed(2)}',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  )),
                        ],
                      ),
                      if (item.quantity > 1)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text('Qty: ${item.quantity}',
                              style: Theme.of(context).textTheme.bodySmall),
                        ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: receipt.people.map((person) {
                          final isAssigned = item.assignedPersons.contains(person);
                          return FilterChip(
                            avatar: PersonAvatar(name: person, size: 24, fontSize: 10),
                            label: Text(person),
                            selected: isAssigned,
                            onSelected: (_) => receipt.togglePersonForItem(index, person),
                          );
                        }).toList(),
                      ),
                      if (item.assignedPersons.isNotEmpty && item.assignedPersons.length > 1)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Each pays: $cs${(item.totalPrice / item.assignedPersons.length).toStringAsFixed(2)}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),

            const SizedBox(height: 16),

            if (_hasUnassigned(receipt))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${_unassignedCount(receipt)} item(s) not assigned',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                  textAlign: TextAlign.center,
                ),
              ),
            FilledButton.icon(
              onPressed: () => Navigator.pushNamed(context, '/tip_calculator'),
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Continue to Tip'),
            ),

            const SizedBox(height: 16),
          ],
        ),
        ),
      ),
    );
  }

  void _assignAllToEveryone(ReceiptProvider receipt) {
    for (int i = 0; i < receipt.items.length; i++) {
      final item = receipt.items[i];
      receipt.updateItem(i, item.copyWith(assignedPersons: List.from(receipt.people)));
    }
  }

  bool _hasUnassigned(ReceiptProvider receipt) {
    return receipt.items.any((item) => item.assignedPersons.isEmpty);
  }

  int _unassignedCount(ReceiptProvider receipt) {
    return receipt.items.where((item) => item.assignedPersons.isEmpty).length;
  }
}

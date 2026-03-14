import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/receipt_provider.dart';
import '../providers/settings_provider.dart';
import '../models/receipt_item.dart';

class ReviewItemsScreen extends StatelessWidget {
  const ReviewItemsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final receipt = context.watch<ReceiptProvider>();
    final cs = context.watch<SettingsProvider>().currencySymbol;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Review Items'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showItemDialog(context, cs),
            tooltip: 'Add Item',
          ),
        ],
      ),
      body: receipt.isProcessing
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: receipt.items.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.receipt_long, size: 64,
                                  color: Theme.of(context).colorScheme.outline),
                              const SizedBox(height: 16),
                              const Text('No items yet. Tap + to add items.'),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: receipt.items.length,
                          itemBuilder: (context, index) {
                            final item = receipt.items[index];
                            return _ItemCard(
                              item: item,
                              currencySymbol: cs,
                              onEdit: () => _showItemDialog(context, cs, index: index, item: item),
                              onDelete: () => receipt.removeItem(index),
                            );
                          },
                        ),
                ),
                _SummaryBar(receipt: receipt, currencySymbol: cs, context: context),
              ],
            ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: FilledButton.icon(
          onPressed: receipt.items.isEmpty
              ? null
              : () => Navigator.pushNamed(context, '/select_profile'),
          icon: const Icon(Icons.arrow_forward),
          label: const Text('Continue to Split'),
        ),
      ),
    );
  }

  void _showItemDialog(BuildContext context, String cs, {int? index, ReceiptItem? item}) {
    final nameCtrl = TextEditingController(text: item?.name ?? '');
    final priceCtrl = TextEditingController(text: item?.price.toStringAsFixed(2) ?? '');
    final qtyCtrl = TextEditingController(text: (item?.quantity ?? 1).toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(index != null ? 'Edit Item' : 'Add Item'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Item Name'),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: priceCtrl,
              decoration: InputDecoration(labelText: 'Price', prefixText: cs),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: qtyCtrl,
              decoration: const InputDecoration(labelText: 'Quantity'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              final price = double.tryParse(priceCtrl.text) ?? 0;
              final qty = int.tryParse(qtyCtrl.text) ?? 1;
              if (name.isEmpty) return;
              final newItem = ReceiptItem(name: name, price: price, quantity: qty);
              final receipt = context.read<ReceiptProvider>();
              if (index != null) {
                receipt.updateItem(index, newItem);
              } else {
                receipt.addItem(newItem);
              }
              Navigator.pop(ctx);
            },
            child: Text(index != null ? 'Update' : 'Add'),
          ),
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  final ReceiptItem item;
  final String currencySymbol;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ItemCard({
    required this.item,
    required this.currencySymbol,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(item.name),
        subtitle: item.quantity > 1 ? Text('Qty: ${item.quantity}') : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('$currencySymbol${item.totalPrice.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.titleMedium),
            IconButton(icon: const Icon(Icons.edit, size: 20), onPressed: onEdit),
            IconButton(icon: const Icon(Icons.delete, size: 20), onPressed: onDelete),
          ],
        ),
      ),
    );
  }
}

class _SummaryBar extends StatelessWidget {
  final ReceiptProvider receipt;
  final String currencySymbol;
  final BuildContext context;

  const _SummaryBar({required this.receipt, required this.currencySymbol, required this.context});

  @override
  Widget build(BuildContext outerContext) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(outerContext).colorScheme.surfaceContainerHighest,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        children: [
          _row('Subtotal', '$currencySymbol${receipt.subtotal.toStringAsFixed(2)}', outerContext),
          const SizedBox(height: 4),
          InkWell(
            onTap: () => _editTax(outerContext),
            child: _row('Tax', '$currencySymbol${receipt.tax.toStringAsFixed(2)}', outerContext,
                trailing: const Icon(Icons.edit, size: 16)),
          ),
          const Divider(),
          _row('Total', '$currencySymbol${receipt.total.toStringAsFixed(2)}', outerContext, bold: true),
        ],
      ),
    );
  }

  Widget _row(String label, String value, BuildContext ctx, {bool bold = false, Widget? trailing}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(children: [
          Text(label, style: bold ? Theme.of(ctx).textTheme.titleMedium : null),
          if (trailing != null) ...[const SizedBox(width: 4), trailing],
        ]),
        Text(value, style: bold ? Theme.of(ctx).textTheme.titleMedium : null),
      ],
    );
  }

  void _editTax(BuildContext ctx) {
    final ctrl = TextEditingController(text: receipt.tax.toStringAsFixed(2));
    showDialog(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Edit Tax'),
        content: TextField(
          controller: ctrl,
          decoration: InputDecoration(prefixText: currencySymbol),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              receipt.setTax(double.tryParse(ctrl.text) ?? 0);
              Navigator.pop(dialogCtx);
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }
}

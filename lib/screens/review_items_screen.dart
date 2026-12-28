import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../providers/receipt_provider.dart';
import '../providers/settings_provider.dart';
import '../models/receipt_item.dart';
import '../services/ocr_service.dart';
import '../widgets/motion_widgets.dart';

class ReviewItemsScreen extends StatefulWidget {
  const ReviewItemsScreen({super.key});

  @override
  State<ReviewItemsScreen> createState() => _ReviewItemsScreenState();
}

class _ReviewItemsScreenState extends State<ReviewItemsScreen> {
  bool _isAddingReceipt = false;

  Future<void> _addAnotherReceipt(BuildContext context, ImageSource source) async {
    setState(() => _isAddingReceipt = true);
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (picked == null) {
        setState(() => _isAddingReceipt = false);
        return;
      }

      final ocrService = OcrService();
      final result = await ocrService.processImage(picked.path);
      ocrService.dispose();

      if (!context.mounted) return;
      final receipt = context.read<ReceiptProvider>();

      if (result.items.isEmpty && result.tax == 0) {
        setState(() => _isAddingReceipt = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No items found in this receipt. Try another photo.')),
        );
        return;
      }

      // Merge items and tax into existing receipt
      for (final item in result.items) {
        receipt.addItem(item);
      }
      if (result.tax > 0) {
        receipt.setTax(receipt.tax + result.tax);
      }

      setState(() => _isAddingReceipt = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Added ${result.items.length} items from receipt')),
      );
    } catch (e) {
      setState(() => _isAddingReceipt = false);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error processing receipt: $e')),
      );
    }
  }

  void _showAddReceiptOptions(BuildContext context) {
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
                _addAnotherReceipt(context, ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Upload from Gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _addAnotherReceipt(context, ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final receipt = context.watch<ReceiptProvider>();
    final cs = context.watch<SettingsProvider>().currencySymbol;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Review Items'),
      ),
      body: (receipt.isProcessing || _isAddingReceipt)
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Items header
                  Text('Items (${receipt.items.length})',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),

                  // Items list or empty state
                  if (receipt.items.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'No items detected. Tap + to add items manually.',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ),
                    )
                  else
                    ...receipt.items.asMap().entries.map((entry) {
                      final index = entry.key;
                      final item = entry.value;
                      return StaggeredFadeSlide(
                        index: index,
                        child: _ItemCard(
                          item: item,
                          currencySymbol: cs,
                          onEdit: () => _showItemDialog(context, cs, index: index, item: item),
                          onDelete: () => receipt.removeItem(index),
                        ),
                      );
                    }),

                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 16),

                  // Summary card (inline, matching Kotlin version)
                  _SummaryCard(receipt: receipt, currencySymbol: cs, context: context),

                  const SizedBox(height: 16),

                  // Add another receipt button
                  OutlinedButton.icon(
                    onPressed: () => _showAddReceiptOptions(context),
                    icon: const Icon(Icons.add_a_photo),
                    label: const Text('Add Another Receipt'),
                  ),

                  const SizedBox(height: 12),

                  // Continue button (inline in scrollable content)
                  FilledButton.icon(
                    onPressed: receipt.items.isEmpty
                        ? null
                        : () => Navigator.pushNamed(context, '/select_profile'),
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Continue to Assignment'),
                  ),

                  // Extra space so FAB doesn't overlap content
                  const SizedBox(height: 80),
                ],
              ),
              ),
            ),
      floatingActionButton: (receipt.isProcessing || _isAddingReceipt)
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _showItemDialog(context, cs),
              icon: const Icon(Icons.add),
              label: const Text('Add Item'),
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

class _SummaryCard extends StatelessWidget {
  final ReceiptProvider receipt;
  final String currencySymbol;
  final BuildContext context;

  const _SummaryCard({required this.receipt, required this.currencySymbol, required this.context});

  @override
  Widget build(BuildContext outerContext) {
    final cs = Theme.of(outerContext).colorScheme;
    return GlowHeroCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          _animatedRow('Subtotal', receipt.subtotal, outerContext),
          const SizedBox(height: 10),
          InkWell(
            onTap: () => _editTax(outerContext),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
              decoration: BoxDecoration(
                border: Border.all(color: cs.primary.withValues(alpha: 0.45)),
                borderRadius: BorderRadius.circular(10),
                color: cs.primaryContainer.withValues(alpha: 0.3),
              ),
              child: _animatedRow(
                'Tax',
                receipt.tax,
                outerContext,
                trailing: Icon(Icons.edit, size: 16, color: cs.primary),
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Divider(),
          const SizedBox(height: 8),
          _animatedRow('Total', receipt.total, outerContext, bold: true),
        ],
      ),
    );
  }

  Widget _animatedRow(String label, double value, BuildContext ctx,
      {bool bold = false, Widget? trailing}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(children: [
          Text(
            label,
            style: bold
                ? Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)
                : Theme.of(ctx).textTheme.bodyMedium,
          ),
          if (trailing != null) ...[const SizedBox(width: 6), trailing],
        ]),
        AnimatedCountUp(
          value: value,
          prefix: currencySymbol,
          duration: const Duration(milliseconds: 280),
          style: bold
              ? Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  )
              : Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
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

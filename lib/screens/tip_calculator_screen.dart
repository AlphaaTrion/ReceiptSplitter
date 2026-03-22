import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/receipt_provider.dart';
import '../providers/settings_provider.dart';

class TipCalculatorScreen extends StatefulWidget {
  const TipCalculatorScreen({super.key});

  @override
  State<TipCalculatorScreen> createState() => _TipCalculatorScreenState();
}

class _TipCalculatorScreenState extends State<TipCalculatorScreen> {
  final _customCtrl = TextEditingController();
  final _subtotalCtrl = TextEditingController();
  final _taxCtrl = TextEditingController();
  bool _initialized = false;
  bool _isStandalone = false;

  // Standalone mode state (not tied to receipt provider)
  double _standaloneSubtotal = 0;
  double _standaloneTax = 0;
  double _standaloneTipPct = 18;
  double _standaloneCustomTip = 0;
  bool _standaloneUseCustom = false;

  static const List<double> _presets = [10, 15, 18, 20, 25];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _isStandalone = ModalRoute.of(context)?.settings.arguments is Map &&
          (ModalRoute.of(context)!.settings.arguments as Map)['standalone'] == true;

      if (!_isStandalone) {
        final receipt = context.read<ReceiptProvider>();
        final settings = context.read<SettingsProvider>();
        if (!receipt.useCustomTip && !_presets.contains(receipt.tipPercentage)) {
          receipt.setTipPercentage(settings.defaultTipPercentage);
        }
      } else {
        final settings = context.read<SettingsProvider>();
        _standaloneTipPct = settings.defaultTipPercentage;
      }
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    _subtotalCtrl.dispose();
    _taxCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.watch<SettingsProvider>().currencySymbol;

    if (_isStandalone) {
      return _buildStandalone(context, cs);
    }

    final receipt = context.watch<ReceiptProvider>();
    return _buildWithReceipt(context, cs, receipt);
  }

  Widget _buildStandalone(BuildContext context, String cs) {
    final tipAmt = _standaloneUseCustom
        ? _standaloneCustomTip
        : _standaloneSubtotal * _standaloneTipPct / 100;
    final grandTotal = _standaloneSubtotal + _standaloneTax + tipAmt;

    return Scaffold(
      appBar: AppBar(title: const Text('Tip Calculator')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Bill Amount', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _subtotalCtrl,
              decoration: InputDecoration(
                prefixText: cs,
                labelText: 'Subtotal',
                border: const OutlineInputBorder(),
                hintText: 'Enter subtotal amount',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (val) {
                setState(() {
                  _standaloneSubtotal = double.tryParse(val) ?? 0;
                });
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _taxCtrl,
              decoration: InputDecoration(
                prefixText: cs,
                labelText: 'Tax (optional)',
                border: const OutlineInputBorder(),
                hintText: 'Enter tax amount',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (val) {
                setState(() {
                  _standaloneTax = double.tryParse(val) ?? 0;
                });
              },
            ),
            const SizedBox(height: 24),
            Text('Tip Percentage', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _presets.map((pct) {
                final selected = !_standaloneUseCustom && _standaloneTipPct == pct;
                return ChoiceChip(
                  label: Text('${pct.toInt()}%'),
                  selected: selected,
                  onSelected: (_) {
                    setState(() {
                      _standaloneTipPct = pct;
                      _standaloneUseCustom = false;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            Text('Custom Tip Amount', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _customCtrl,
              decoration: InputDecoration(
                prefixText: cs,
                border: const OutlineInputBorder(),
                hintText: 'Enter custom tip amount',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (val) {
                setState(() {
                  _standaloneCustomTip = double.tryParse(val) ?? 0;
                  _standaloneUseCustom = true;
                });
              },
            ),
            const SizedBox(height: 32),
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _row(context, 'Subtotal', '$cs${_standaloneSubtotal.toStringAsFixed(2)}'),
                    const SizedBox(height: 4),
                    _row(context, 'Tax', '$cs${_standaloneTax.toStringAsFixed(2)}'),
                    const SizedBox(height: 4),
                    _row(context, 'Tip', '$cs${tipAmt.toStringAsFixed(2)}',
                        subtitle: _standaloneUseCustom
                            ? 'Custom amount'
                            : '${_standaloneTipPct.toInt()}% of subtotal'),
                    const Divider(height: 16),
                    _row(context, 'Grand Total', '$cs${grandTotal.toStringAsFixed(2)}',
                        bold: true),
                  ],
                ),
              ),
            ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWithReceipt(BuildContext context, String cs, ReceiptProvider receipt) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tip Calculator')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text('Subtotal', style: Theme.of(context).textTheme.bodyLarge),
                    Text('$cs${receipt.subtotal.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.headlineMedium),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('Tip Percentage', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _presets.map((pct) {
                final selected = !receipt.useCustomTip && receipt.tipPercentage == pct;
                return ChoiceChip(
                  label: Text('${pct.toInt()}%'),
                  selected: selected,
                  onSelected: (_) => receipt.setTipPercentage(pct),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            Text('Custom Tip Amount', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _customCtrl,
              decoration: InputDecoration(
                prefixText: cs,
                border: const OutlineInputBorder(),
                hintText: 'Enter custom tip amount',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (val) {
                final amount = double.tryParse(val);
                if (amount != null) {
                  receipt.setCustomTipAmount(amount);
                }
              },
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Calculate tip on total (incl. tax)'),
              subtitle: Text(receipt.tipOnTotal
                  ? 'Tip based on subtotal + tax'
                  : 'Tip based on subtotal only'),
              value: receipt.tipOnTotal,
              onChanged: (val) => receipt.setTipOnTotal(val),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 16),
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _row(context, 'Subtotal', '$cs${receipt.subtotal.toStringAsFixed(2)}'),
                    const SizedBox(height: 4),
                    _row(context, 'Tax', '$cs${receipt.tax.toStringAsFixed(2)}'),
                    const SizedBox(height: 4),
                    _row(context, 'Tip', '$cs${receipt.tipAmount.toStringAsFixed(2)}',
                        subtitle: receipt.useCustomTip
                            ? 'Custom amount'
                            : '${receipt.tipPercentage.toInt()}% of ${receipt.tipOnTotal ? 'total' : 'subtotal'}'),
                    const Divider(height: 16),
                    _row(context, 'Grand Total', '$cs${receipt.grandTotal.toStringAsFixed(2)}',
                        bold: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Continue button (inline in scrollable content)
            FilledButton.icon(
              onPressed: () => Navigator.pushNamed(context, '/summary'),
              icon: const Icon(Icons.arrow_forward),
              label: const Text('View Summary'),
            ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value,
      {String? subtitle, bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: bold ? Theme.of(context).textTheme.titleMedium : null),
            if (subtitle != null)
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        Text(value,
            style: bold
                ? Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)
                : Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}

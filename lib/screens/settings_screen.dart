import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../models/currency.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
          // Currency selector
          Card(
            child: ListTile(
              leading: const Icon(Icons.attach_money),
              title: const Text('Currency'),
              subtitle: Text('${settings.currency.displayName} (${settings.currency.symbol})'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showCurrencyPicker(context, settings),
            ),
          ),
          const SizedBox(height: 8),

          // Default tip percentage
          Card(
            child: ListTile(
              leading: const Icon(Icons.percent),
              title: const Text('Default Tip Percentage'),
              subtitle: Text('${settings.defaultTipPercentage.toInt()}%'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showTipDialog(context, settings),
            ),
          ),
          const SizedBox(height: 8),

          // Dark mode toggle
          Card(
            child: SwitchListTile(
              secondary: Icon(settings.isDarkMode ? Icons.dark_mode : Icons.light_mode),
              title: const Text('Dark Mode'),
              subtitle: Text(settings.isDarkMode ? 'Dark theme enabled' : 'Light theme enabled'),
              value: settings.isDarkMode,
              onChanged: (val) => settings.setDarkMode(val),
            ),
          ),
          const SizedBox(height: 24),

          // About section
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('About'),
                  subtitle: const Text('Bill Split v1.2.0'),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.receipt_long),
                  title: Text('Split receipts easily'),
                  subtitle: Text(
                    'Snap a receipt, assign items, split the bill. '
                    'Manage profiles, track group splits with running tabs, '
                    'and settle up with friends — all offline.'),
                ),
              ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCurrencyPicker(BuildContext context, SettingsProvider settings) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.3,
        expand: false,
        builder: (_, scrollController) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Select Currency',
                  style: Theme.of(context).textTheme.titleLarge),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: Currency.values.length,
                itemBuilder: (_, index) {
                  final currency = Currency.values[index];
                  final isSelected = currency == settings.currency;
                  return ListTile(
                    leading: Text(currency.symbol,
                        style: const TextStyle(fontSize: 20)),
                    title: Text(currency.displayName),
                    subtitle: Text(currency.code),
                    trailing: isSelected
                        ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
                        : null,
                    selected: isSelected,
                    onTap: () {
                      settings.setCurrency(currency);
                      Navigator.pop(ctx);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTipDialog(BuildContext context, SettingsProvider settings) {
    final ctrl = TextEditingController(
        text: settings.defaultTipPercentage.toInt().toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Default Tip Percentage'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            suffixText: '%',
            border: OutlineInputBorder(),
          ),
          keyboardType: TextInputType.number,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final val = double.tryParse(ctrl.text);
              if (val != null && val >= 0 && val <= 100) {
                settings.setDefaultTipPercentage(val);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

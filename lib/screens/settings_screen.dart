import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../models/currency.dart';
import '../services/payment_service.dart';
import '../widgets/motion_widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            StaggeredFadeSlide(
              index: 0,
              child: Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  'Preferences',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ),
            StaggeredFadeSlide(
              index: 1,
              child: TactileMotionCard(
                accentColor: const Color(0xFF10B981),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                onTap: () => _showCurrencyPicker(context, settings),
                child: Row(
                  children: [
                    _iconBadge(Icons.attach_money, const Color(0xFF10B981)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Currency',
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  )),
                          const SizedBox(height: 2),
                          Text(
                            '${settings.currency.displayName} (${settings.currency.symbol})',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            StaggeredFadeSlide(
              index: 2,
              child: TactileMotionCard(
                accentColor: const Color(0xFF0EA5E9),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                onTap: () => _showTipDialog(context, settings),
                child: Row(
                  children: [
                    _iconBadge(Icons.percent, const Color(0xFF0EA5E9)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Default Tip Percentage',
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  )),
                          const SizedBox(height: 2),
                          Text(
                            '${settings.defaultTipPercentage.toInt()}%',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            StaggeredFadeSlide(
              index: 3,
              child: TactileMotionCard(
                accentColor: const Color(0xFF8B5CF6),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                onTap: () => settings.setDarkMode(!settings.isDarkMode),
                child: Row(
                  children: [
                    _iconBadge(
                      settings.isDarkMode ? Icons.dark_mode : Icons.light_mode,
                      const Color(0xFF8B5CF6),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Dark Mode',
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  )),
                          const SizedBox(height: 2),
                          Text(
                            settings.isDarkMode ? 'Dark theme enabled' : 'Light theme enabled',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: settings.isDarkMode,
                      onChanged: (val) => settings.setDarkMode(val),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            StaggeredFadeSlide(
              index: 4,
              child: TactileMotionCard(
                accentColor: settings.defaultPaymentApp.brandColor,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                onTap: () => _showPaymentAppPicker(context, settings),
                child: Row(
                  children: [
                    _iconBadge(
                      settings.defaultPaymentApp.icon,
                      settings.defaultPaymentApp.brandColor,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Default Payment App',
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  )),
                          const SizedBox(height: 2),
                          Text(
                            '${settings.defaultPaymentApp.displayName}  •  Cash App, PayPal, Zelle',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            StaggeredFadeSlide(
              index: 4,
              child: Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  'About',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ),
            StaggeredFadeSlide(
              index: 5,
              child: GlowHeroCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _iconBadge(Icons.receipt_long, cs.primary),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bill Split',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            Text(
                              'Bill Split v1.3.0',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Snap a receipt, assign items, split the bill. '
                      'Manage profiles, track group splits with running tabs, '
                      'and settle up with friends — all offline.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            height: 1.45,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconBadge(IconData icon, Color color) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 20),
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

  void _showPaymentAppPicker(BuildContext context, SettingsProvider settings) {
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
                'Default Payment App',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Highlighted first when tapping Pay on splits and settlements.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 14),
              ...PaymentApp.values.map((app) {
                final selected = settings.defaultPaymentApp == app;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TactileMotionCard(
                    accentColor: app.brandColor,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    onTap: () {
                      settings.setDefaultPaymentApp(app);
                      Navigator.pop(ctx);
                    },
                    child: Row(
                      children: [
                        _iconBadge(app.icon, app.brandColor),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                app.displayName,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                app == PaymentApp.zelle
                                    ? 'Copies email/phone + amount for your bank app'
                                    : 'Deep-links directly with recipient & amount',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        if (selected)
                          Icon(Icons.check_circle, color: app.brandColor),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

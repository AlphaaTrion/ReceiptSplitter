import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../services/payment_service.dart';
import 'motion_widgets.dart';
import 'person_avatar.dart';

Future<void> showPaymentSheet({
  required BuildContext context,
  required String recipientName,
  required double amount,
  required String currencySymbol,
  String? memo,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _PaymentBottomSheet(
      recipientName: recipientName,
      amount: amount,
      currencySymbol: currencySymbol,
      memo: memo,
    ),
  );
}

class _PaymentBottomSheet extends StatefulWidget {
  final String recipientName;
  final double amount;
  final String currencySymbol;
  final String? memo;

  const _PaymentBottomSheet({
    required this.recipientName,
    required this.amount,
    required this.currencySymbol,
    this.memo,
  });

  @override
  State<_PaymentBottomSheet> createState() => _PaymentBottomSheetState();
}

class _PaymentBottomSheetState extends State<_PaymentBottomSheet> {
  bool _editingHandles = false;
  late TextEditingController _venmoCtrl;
  late TextEditingController _cashAppCtrl;
  late TextEditingController _paypalCtrl;
  late TextEditingController _zelleCtrl;

  @override
  void initState() {
    super.initState();
    final existing =
        context.read<SettingsProvider>().getPaymentHandles(widget.recipientName);
    _venmoCtrl = TextEditingController(text: existing?.venmo ?? '');
    _cashAppCtrl = TextEditingController(text: existing?.cashApp ?? '');
    _paypalCtrl = TextEditingController(text: existing?.paypal ?? '');
    _zelleCtrl = TextEditingController(text: existing?.zelle ?? '');
  }

  @override
  void dispose() {
    _venmoCtrl.dispose();
    _cashAppCtrl.dispose();
    _paypalCtrl.dispose();
    _zelleCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveHandles() async {
    await context.read<SettingsProvider>().setPaymentHandles(
          widget.recipientName,
          PersonPaymentHandles(
            venmo: _venmoCtrl.text.trim(),
            cashApp: _cashAppCtrl.text.trim(),
            paypal: _paypalCtrl.text.trim(),
            zelle: _zelleCtrl.text.trim(),
          ),
        );
    if (mounted) {
      setState(() => _editingHandles = false);
    }
  }

  Future<void> _triggerPayment(PaymentApp app) async {
    final settings = context.read<SettingsProvider>();
    final handles = settings.getPaymentHandles(widget.recipientName);
    final result = await PaymentService.launchPayment(
      app: app,
      recipientName: widget.recipientName,
      amount: widget.amount,
      currencySymbol: widget.currencySymbol,
      currencyCode: settings.currency.name.replaceAll('_', ''),
      handles: handles,
      zelleBank: settings.zelleBankApp,
      zelleCustomTarget: settings.zelleCustomTarget,
      memo: widget.memo,
    );
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(result.message),
      ),
    );
  }

  Future<void> _copyZelleOnly() async {
    final settings = context.read<SettingsProvider>();
    final handles = settings.getPaymentHandles(widget.recipientName);
    final copyText = PaymentService.buildZelleCopyText(
      recipientName: widget.recipientName,
      handle: handles?.handleFor(PaymentApp.zelle),
      amount: widget.amount,
      currencySymbol: widget.currencySymbol,
      memo: widget.memo,
    );
    await Clipboard.setData(ClipboardData(text: copyText));
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Copied for Zelle: $copyText'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final cs = Theme.of(context).colorScheme;
    final handles = settings.getPaymentHandles(widget.recipientName);

    // Order apps with the user's default app first
    final orderedApps = [
      settings.defaultPaymentApp,
      ...PaymentApp.values.where((a) => a != settings.defaultPaymentApp),
    ];

    final mq = MediaQuery.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          bottom: mq.viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                PersonAvatar(name: widget.recipientName, size: 42, fontSize: 16),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pay ${widget.recipientName}',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      Text(
                        '${widget.currencySymbol}${widget.amount.toStringAsFixed(2)}'
                        '${widget.memo != null && widget.memo!.isNotEmpty ? '  •  ${widget.memo}' : ''}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: cs.primary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: () =>
                      setState(() => _editingHandles = !_editingHandles),
                  icon: Icon(_editingHandles ? Icons.close : Icons.edit, size: 16),
                  label: Text(_editingHandles ? 'Cancel' : 'Handles'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: _editingHandles
                  ? Column(
                      key: const ValueKey('edit'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _venmoCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Venmo (@username)',
                            hintText: '@alice',
                            prefixIcon: Icon(Icons.send),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _cashAppCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Cash App (\$cashtag)',
                            hintText: r'$alice',
                            prefixIcon: Icon(Icons.attach_money),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _paypalCtrl,
                          decoration: const InputDecoration(
                            labelText: 'PayPal.Me username',
                            hintText: 'alicepay',
                            prefixIcon: Icon(Icons.account_balance_wallet),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _zelleCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Zelle email or phone',
                            hintText: 'alice@example.com',
                            prefixIcon: Icon(Icons.account_balance),
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: _saveHandles,
                          icon: const Icon(Icons.check),
                          label: Text('Save ${widget.recipientName}\'s Handles'),
                        ),
                      ],
                    )
                  : Column(
                      key: const ValueKey('pay'),
                      children: orderedApps.map((app) {
                        final savedHandle = handles?.handleFor(app);
                        final isDefault = app == settings.defaultPaymentApp;
                        final subtitle = switch (app) {
                          PaymentApp.venmo => savedHandle != null
                              ? 'Opens Venmo with @${PaymentService.cleanVenmoHandle(savedHandle)}, amount & memo'
                              : 'Opens Venmo (tap Handles to save @username)',
                          PaymentApp.cashApp => savedHandle != null
                              ? 'Opens Cash App with ${PaymentService.formatCashTag(savedHandle)} & exact amount'
                              : 'Opens Cash App (tap Handles to save \$cashtag)',
                          PaymentApp.paypal => savedHandle != null
                              ? 'Opens PayPal.Me/${PaymentService.cleanPayPalHandle(savedHandle)} with exact amount'
                              : 'Opens PayPal (tap Handles to save username)',
                          PaymentApp.zelle => settings.zelleBankApp == ZelleBankApp.none
                              ? (savedHandle != null
                                  ? 'Copies "$savedHandle" & amount (pick bank app in Settings)'
                                  : 'Copies name & amount (pick bank app in Settings)')
                              : (savedHandle != null
                                  ? 'Copies "$savedHandle" & opens ${settings.zelleBankApp.displayName}'
                                  : 'Copies details & opens ${settings.zelleBankApp.displayName}'),
                        };

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: TactileMotionCard(
                            accentColor: app.brandColor,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            onTap: () => _triggerPayment(app),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: app.brandColor.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(app.icon, color: app.brandColor, size: 22),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            app.displayName,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.copyWith(fontWeight: FontWeight.w700),
                                          ),
                                          if (isDefault) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: app.brandColor.withValues(alpha: 0.16),
                                                borderRadius: BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                'DEFAULT',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  color: app.brandColor,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        subtitle,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(color: cs.onSurfaceVariant),
                                      ),
                                    ],
                                  ),
                                ),
                                if (app == PaymentApp.zelle)
                                  IconButton(
                                    tooltip: 'Copy only',
                                    icon: const Icon(Icons.copy, size: 18),
                                    onPressed: _copyZelleOnly,
                                  ),
                                Icon(Icons.open_in_new,
                                    size: 18, color: cs.onSurfaceVariant),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

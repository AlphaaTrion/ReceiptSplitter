import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

enum PaymentApp {
  cashApp('cash_app', 'Cash App', Color(0xFF00D632), Icons.attach_money, r'$cashtag'),
  paypal('paypal', 'PayPal', Color(0xFF0070BA), Icons.account_balance_wallet, 'PayPal.Me username'),
  zelle('zelle', 'Zelle', Color(0xFF6D1ED4), Icons.account_balance, 'Email or phone');

  final String id;
  final String displayName;
  final Color brandColor;
  final IconData icon;
  final String handleHint;

  const PaymentApp(
    this.id,
    this.displayName,
    this.brandColor,
    this.icon,
    this.handleHint,
  );

  static PaymentApp fromId(String? id) {
    return PaymentApp.values.firstWhere(
      (app) => app.id == id,
      orElse: () => PaymentApp.cashApp,
    );
  }
}

class PersonPaymentHandles {
  final String? cashApp;
  final String? paypal;
  final String? zelle;

  const PersonPaymentHandles({
    this.cashApp,
    this.paypal,
    this.zelle,
  });

  bool get isEmpty =>
      (cashApp == null || cashApp!.trim().isEmpty) &&
      (paypal == null || paypal!.trim().isEmpty) &&
      (zelle == null || zelle!.trim().isEmpty);

  String? handleFor(PaymentApp app) {
    final raw = switch (app) {
      PaymentApp.cashApp => cashApp,
      PaymentApp.paypal => paypal,
      PaymentApp.zelle => zelle,
    };
    if (raw == null) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Map<String, dynamic> toJson() => {
        if (cashApp != null && cashApp!.trim().isNotEmpty) 'cashApp': cashApp!.trim(),
        if (paypal != null && paypal!.trim().isNotEmpty) 'paypal': paypal!.trim(),
        if (zelle != null && zelle!.trim().isNotEmpty) 'zelle': zelle!.trim(),
      };

  factory PersonPaymentHandles.fromJson(Map<String, dynamic> json) {
    return PersonPaymentHandles(
      cashApp: json['cashApp'] as String?,
      paypal: json['paypal'] as String?,
      zelle: json['zelle'] as String?,
    );
  }

  String formattedSummary() {
    final parts = <String>[];
    final ca = handleFor(PaymentApp.cashApp);
    if (ca != null) {
      parts.add('Cash App: ${PaymentService.formatCashTag(ca)}');
    }
    final pp = handleFor(PaymentApp.paypal);
    if (pp != null) {
      parts.add('PayPal: ${PaymentService.cleanPayPalHandle(pp)}');
    }
    final z = handleFor(PaymentApp.zelle);
    if (z != null) {
      parts.add('Zelle: $z');
    }
    return parts.join('  •  ');
  }
}

class PaymentLaunchResult {
  final bool launched;
  final String message;

  const PaymentLaunchResult({
    required this.launched,
    required this.message,
  });
}

class PaymentService {
  static String formatCashTag(String handle) {
    final cleaned = handle
        .trim()
        .replaceFirst(RegExp(r'^https?://(www\.)?cash\.app/', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^[\$@]+'), '')
        .replaceAll(RegExp(r'[/?#].*$'), '');
    return cleaned.isEmpty ? '' : '\$$cleaned';
  }

  static String cleanPayPalHandle(String handle) {
    return handle
        .trim()
        .replaceFirst(
          RegExp(r'^https?://(www\.)?(paypal\.me|paypal\.com/paypalme)/', caseSensitive: false),
          '',
        )
        .replaceFirst(RegExp(r'^@+'), '')
        .replaceAll(RegExp(r'/.*$'), '');
  }

  /// Build the Cash App App Link / Universal Link.
  /// Pre-fills recipient and exact amount for USD splits; omits the amount for
  /// non-USD currencies so Cash App does not misinterpret it as USD.
  static Uri buildCashAppUri({
    String? handle,
    required double amount,
    String currencyCode = 'USD',
  }) {
    final code = currencyCode.replaceAll('_', '').toUpperCase();
    final formattedAmount = amount.toStringAsFixed(2);
    final tag = handle != null ? formatCashTag(handle) : '';
    if (tag.isNotEmpty) {
      if (code == 'USD') {
        return Uri.parse('https://cash.app/$tag/$formattedAmount');
      }
      return Uri.parse('https://cash.app/$tag');
    }
    return Uri.parse('https://cash.app/');
  }

  static const Set<String> _paypalSupportedCurrencies = {
    'AUD', 'BRL', 'CAD', 'CHF', 'CZK', 'DKK', 'EUR', 'GBP',
    'HKD', 'HUF', 'ILS', 'JPY', 'MXN', 'MYR', 'NOK', 'NZD',
    'PHP', 'PLN', 'SEK', 'SGD', 'THB', 'TWD', 'USD',
  };

  static const Set<String> _paypalZeroDecimalCurrencies = {
    'HUF', 'JPY', 'TWD',
  };

  /// Build the PayPal.Me deep link.
  /// Pre-fills recipient, exact amount, and ISO currency code for PayPal-supported
  /// currencies (rounding zero-decimal currencies like JPY); omits the amount for
  /// unsupported currencies so PayPal does not reject the link.
  static Uri buildPayPalUri({
    String? handle,
    required double amount,
    String currencyCode = 'USD',
  }) {
    final code = currencyCode.replaceAll('_', '').toUpperCase();
    final user = handle != null ? cleanPayPalHandle(handle) : '';
    if (user.isNotEmpty) {
      if (!_paypalSupportedCurrencies.contains(code)) {
        return Uri.parse('https://www.paypal.com/paypalme/$user');
      }
      final formattedAmount = _paypalZeroDecimalCurrencies.contains(code)
          ? amount.round().toString()
          : amount.toStringAsFixed(2);
      final suffix = code == 'USD' ? formattedAmount : '$formattedAmount$code';
      return Uri.parse('https://www.paypal.com/paypalme/$user/$suffix');
    }
    return Uri.parse('https://www.paypal.com/myaccount/transfer/homepage');
  }

  /// Build a clipboard-friendly Zelle transfer line (since Zelle has no public transfer deep-link URL).
  static String buildZelleCopyText({
    required String recipientName,
    String? handle,
    required double amount,
    required String currencySymbol,
    String? memo,
  }) {
    final target = (handle != null && handle.trim().isNotEmpty) ? handle.trim() : recipientName;
    final amountStr = '$currencySymbol${amount.toStringAsFixed(2)}';
    if (memo != null && memo.trim().isNotEmpty) {
      return '$target — $amountStr (${memo.trim()})';
    }
    return '$target — $amountStr';
  }

  static Uri buildZelleDirectoryUri() {
    return Uri.parse('https://www.zellepay.com/get-started');
  }

  static Future<PaymentLaunchResult> launchPayment({
    required PaymentApp app,
    required String recipientName,
    required double amount,
    required String currencySymbol,
    String currencyCode = 'USD',
    PersonPaymentHandles? handles,
    String? memo,
  }) async {
    final handle = handles?.handleFor(app);
    final normalizedCode = currencyCode.replaceAll('_', '').toUpperCase();

    if (app == PaymentApp.zelle) {
      final copyText = buildZelleCopyText(
        recipientName: recipientName,
        handle: handle,
        amount: amount,
        currencySymbol: currencySymbol,
        memo: memo,
      );
      await Clipboard.setData(ClipboardData(text: copyText));
      final launched = await launchUrl(
        buildZelleDirectoryUri(),
        mode: LaunchMode.externalApplication,
      );
      return PaymentLaunchResult(
        launched: launched,
        message: 'Copied Zelle details ($copyText) to clipboard',
      );
    }

    final uri = switch (app) {
      PaymentApp.cashApp => buildCashAppUri(
          handle: handle,
          amount: amount,
          currencyCode: normalizedCode,
        ),
      PaymentApp.paypal => buildPayPalUri(
          handle: handle,
          amount: amount,
          currencyCode: normalizedCode,
        ),
      PaymentApp.zelle => buildZelleDirectoryUri(),
    };

    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (launched) {
      if (app == PaymentApp.cashApp && normalizedCode != 'USD') {
        return PaymentLaunchResult(
          launched: true,
          message:
              'Opening Cash App (enter $currencySymbol${amount.toStringAsFixed(2)} — Cash App links only pre-fill USD)',
        );
      }
      return PaymentLaunchResult(
        launched: true,
        message: 'Opening ${app.displayName} for $currencySymbol${amount.toStringAsFixed(2)}',
      );
    }
    return PaymentLaunchResult(
      launched: false,
      message: 'Could not open ${app.displayName}. Is it installed?',
    );
  }
}

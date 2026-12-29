import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

enum PaymentApp {
  venmo('venmo', 'Venmo', Color(0xFF008CFF), Icons.send, '@username'),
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
      orElse: () => PaymentApp.venmo,
    );
  }
}

enum ZelleBankApp {
  none('none', 'Copy Only (No Bank App)', null, null),
  chase('chase', 'Chase', 'com.chase.sig.android', 'https://www.chase.com'),
  bofa('bofa', 'Bank of America', 'com.infonow.bofa', 'https://www.bankofamerica.com'),
  wellsFargo('wells_fargo', 'Wells Fargo', 'com.wf.wellsfargomobile', 'https://www.wellsfargo.com'),
  citi('citi', 'Citi', 'com.citi.citimobile', 'https://www.citi.com'),
  capitalOne('capital_one', 'Capital One', 'com.konylabs.capitalone', 'https://www.capitalone.com'),
  usBank('us_bank', 'U.S. Bank', 'com.usbank.mobilebanking', 'https://www.usbank.com'),
  pnc('pnc', 'PNC Bank', 'com.pnc.ecommerce.mobile', 'https://www.pnc.com'),
  tdBank('td_bank', 'TD Bank', 'com.tdbank', 'https://www.td.com'),
  truist('truist', 'Truist', 'com.truist.mobile.android.banking', 'https://www.truist.com'),
  navyFederal('navy_federal', 'Navy Federal', 'com.navyfederal.android', 'https://www.navyfederal.org'),
  discover('discover', 'Discover', 'com.discoverfinancial.mobile', 'https://www.discover.com'),
  ally('ally', 'Ally Bank', 'com.ally.MobileBanking', 'https://www.ally.com'),
  custom('custom', 'Custom App / URL', null, null);

  final String id;
  final String displayName;
  final String? androidPackage;
  final String? fallbackWebUrl;

  const ZelleBankApp(
    this.id,
    this.displayName,
    this.androidPackage,
    this.fallbackWebUrl,
  );

  static ZelleBankApp fromId(String? id) {
    return ZelleBankApp.values.firstWhere(
      (b) => b.id == id,
      orElse: () => ZelleBankApp.none,
    );
  }
}

class PersonPaymentHandles {
  final String? venmo;
  final String? cashApp;
  final String? paypal;
  final String? zelle;

  const PersonPaymentHandles({
    this.venmo,
    this.cashApp,
    this.paypal,
    this.zelle,
  });

  bool get isEmpty =>
      (venmo == null || venmo!.trim().isEmpty) &&
      (cashApp == null || cashApp!.trim().isEmpty) &&
      (paypal == null || paypal!.trim().isEmpty) &&
      (zelle == null || zelle!.trim().isEmpty);

  String? handleFor(PaymentApp app) {
    final raw = switch (app) {
      PaymentApp.venmo => venmo,
      PaymentApp.cashApp => cashApp,
      PaymentApp.paypal => paypal,
      PaymentApp.zelle => zelle,
    };
    if (raw == null) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Map<String, dynamic> toJson() => {
        if (venmo != null && venmo!.trim().isNotEmpty) 'venmo': venmo!.trim(),
        if (cashApp != null && cashApp!.trim().isNotEmpty) 'cashApp': cashApp!.trim(),
        if (paypal != null && paypal!.trim().isNotEmpty) 'paypal': paypal!.trim(),
        if (zelle != null && zelle!.trim().isNotEmpty) 'zelle': zelle!.trim(),
      };

  factory PersonPaymentHandles.fromJson(Map<String, dynamic> json) {
    return PersonPaymentHandles(
      venmo: json['venmo'] as String?,
      cashApp: json['cashApp'] as String?,
      paypal: json['paypal'] as String?,
      zelle: json['zelle'] as String?,
    );
  }

  String formattedSummary() {
    final parts = <String>[];
    final v = handleFor(PaymentApp.venmo);
    if (v != null) {
      parts.add('Venmo: @${PaymentService.cleanVenmoHandle(v)}');
    }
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
  static const _appLauncherChannel = MethodChannel('com.billsplit/app_launcher');

  static Future<bool> launchAndroidApp(String packageName) async {
    try {
      final result = await _appLauncherChannel.invokeMethod<bool>(
        'launchApp',
        {'packageName': packageName},
      );
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isAndroidAppInstalled(String packageName) async {
    try {
      final result = await _appLauncherChannel.invokeMethod<bool>(
        'isAppInstalled',
        {'packageName': packageName},
      );
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static String cleanVenmoHandle(String handle) {
    return handle
        .trim()
        .replaceFirst(
          RegExp(r'^https?://(www\.)?(venmo\.com|account\.venmo\.com/u)/', caseSensitive: false),
          '',
        )
        .replaceFirst(RegExp(r'^u/', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^@+'), '')
        .replaceAll(RegExp(r'[/?#].*$'), '');
  }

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
        .replaceAll(RegExp(r'[/?#].*$'), '');
  }

  /// Build the native Venmo deep link (`venmo://paycharge?...`).
  /// Pre-fills recipient, exact USD amount, and memo note.
  static Uri buildVenmoAppUri({
    String? handle,
    required double amount,
    String currencyCode = 'USD',
    String? memo,
  }) {
    final code = currencyCode.replaceAll('_', '').toUpperCase();
    final user = handle != null ? cleanVenmoHandle(handle) : '';
    final params = <String, String>{
      'txn': 'pay',
      if (user.isNotEmpty) 'recipients': user,
      if (code == 'USD') 'amount': amount.toStringAsFixed(2),
      if (memo != null && memo.trim().isNotEmpty) 'note': memo.trim(),
    };
    return Uri(scheme: 'venmo', host: 'paycharge', queryParameters: params);
  }

  /// Build the Venmo HTTPS fallback link when the native app scheme cannot open.
  static Uri buildVenmoWebUri({
    String? handle,
    required double amount,
    String currencyCode = 'USD',
    String? memo,
  }) {
    final code = currencyCode.replaceAll('_', '').toUpperCase();
    final user = handle != null ? cleanVenmoHandle(handle) : '';
    final params = <String, String>{
      'txn': 'pay',
      if (code == 'USD') 'amount': amount.toStringAsFixed(2),
      if (memo != null && memo.trim().isNotEmpty) 'note': memo.trim(),
    };
    if (user.isNotEmpty) {
      return Uri.https('venmo.com', '/$user', params);
    }
    return Uri.https('venmo.com', '/');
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

  /// Build a clipboard-friendly Zelle transfer line.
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

  static Future<PaymentLaunchResult> launchPayment({
    required PaymentApp app,
    required String recipientName,
    required double amount,
    required String currencySymbol,
    String currencyCode = 'USD',
    PersonPaymentHandles? handles,
    ZelleBankApp zelleBank = ZelleBankApp.none,
    String? zelleCustomTarget,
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

      if (zelleBank == ZelleBankApp.none) {
        return PaymentLaunchResult(
          launched: true,
          message: 'Copied Zelle details ($copyText). Set a bank app in Settings to auto-open it.',
        );
      }

      if (zelleBank == ZelleBankApp.custom) {
        final target = zelleCustomTarget?.trim() ?? '';
        if (target.isEmpty) {
          return PaymentLaunchResult(
            launched: true,
            message: 'Copied Zelle details ($copyText). Set your custom bank app in Settings.',
          );
        }
        if (target.contains('://')) {
          final uri = Uri.tryParse(target);
          final opened = uri != null &&
              await launchUrl(uri, mode: LaunchMode.externalApplication);
          return PaymentLaunchResult(
            launched: opened,
            message: opened
                ? 'Copied Zelle details — opening custom bank link'
                : 'Copied Zelle details ($copyText), but could not open "$target"',
          );
        }
        final opened = await launchAndroidApp(target);
        return PaymentLaunchResult(
          launched: opened,
          message: opened
              ? 'Copied Zelle details — opening your bank app'
              : 'Copied Zelle details ($copyText), but "$target" is not installed',
        );
      }

      // Launch the configured US bank app natively on Android
      final pkg = zelleBank.androidPackage;
      if (pkg != null) {
        final openedNative = await launchAndroidApp(pkg);
        if (openedNative) {
          return PaymentLaunchResult(
            launched: true,
            message: 'Copied Zelle details ($copyText) — opening ${zelleBank.displayName}',
          );
        }
      }

      // Fallback to the bank's web URL if the app isn't installed
      final fallback = zelleBank.fallbackWebUrl;
      if (fallback != null) {
        final openedWeb = await launchUrl(
          Uri.parse(fallback),
          mode: LaunchMode.externalApplication,
        );
        return PaymentLaunchResult(
          launched: openedWeb,
          message: openedWeb
              ? 'Copied Zelle details ($copyText) — ${zelleBank.displayName} app not found, opened website'
              : 'Copied Zelle details ($copyText) — install ${zelleBank.displayName} app to auto-open',
        );
      }

      return PaymentLaunchResult(
        launched: true,
        message: 'Copied Zelle details ($copyText) to clipboard',
      );
    }

    if (app == PaymentApp.venmo) {
      final appUri = buildVenmoAppUri(
        handle: handle,
        amount: amount,
        currencyCode: normalizedCode,
        memo: memo,
      );
      var launched = await launchUrl(appUri, mode: LaunchMode.externalApplication);
      if (!launched) {
        final webUri = buildVenmoWebUri(
          handle: handle,
          amount: amount,
          currencyCode: normalizedCode,
          memo: memo,
        );
        launched = await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
      if (launched) {
        if (normalizedCode != 'USD') {
          return PaymentLaunchResult(
            launched: true,
            message:
                'Opening Venmo (enter $currencySymbol${amount.toStringAsFixed(2)} — Venmo links only pre-fill USD)',
          );
        }
        return PaymentLaunchResult(
          launched: true,
          message: 'Opening Venmo for $currencySymbol${amount.toStringAsFixed(2)}',
        );
      }
      return const PaymentLaunchResult(
        launched: false,
        message: 'Could not open Venmo. Is it installed?',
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
      PaymentApp.venmo || PaymentApp.zelle => Uri.parse('https://venmo.com/'),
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

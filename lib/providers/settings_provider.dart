import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/currency.dart';
import '../services/payment_service.dart';

class SettingsProvider extends ChangeNotifier {
  Currency _currency = Currency.USD;
  double _defaultTipPercentage = 18.0;
  bool _isDarkMode = false;
  bool _hasSeenOnboarding = false;
  bool _settingsLoaded = false;
  PaymentApp _defaultPaymentApp = PaymentApp.venmo;
  ZelleBankApp _zelleBankApp = ZelleBankApp.none;
  String? _zelleCustomTarget;
  Map<String, PersonPaymentHandles> _paymentHandles = {};
  Map<int, Set<String>> _settledHistoryEntries = {};
  Map<int, Map<String, List<String>>> _groupSplitMerges = {};

  Currency get currency => _currency;
  String get currencySymbol => _currency.symbol;
  double get defaultTipPercentage => _defaultTipPercentage;
  bool get isDarkMode => _isDarkMode;
  bool get hasSeenOnboarding => _hasSeenOnboarding;
  bool get settingsLoaded => _settingsLoaded;
  PaymentApp get defaultPaymentApp => _defaultPaymentApp;
  ZelleBankApp get zelleBankApp => _zelleBankApp;
  String? get zelleCustomTarget => _zelleCustomTarget;
  Map<String, PersonPaymentHandles> get allPaymentHandles =>
      Map.unmodifiable(_paymentHandles);

  String _normalizeKey(String personName) => personName.trim().toLowerCase();

  PersonPaymentHandles? getPaymentHandles(String personName) {
    return _paymentHandles[_normalizeKey(personName)];
  }

  bool isHistoryPersonSettled(int historyId, String personName) {
    final people = _settledHistoryEntries[historyId];
    if (people == null) return false;
    return people.contains(_normalizeKey(personName));
  }

  int settledHistoryCount(int historyId) {
    return _settledHistoryEntries[historyId]?.length ?? 0;
  }

  Map<String, List<String>> getGroupSplitMerges(int groupSplitId) {
    final merges = _groupSplitMerges[groupSplitId];
    if (merges == null) return const {};
    return merges.map((k, v) => MapEntry(k, List<String>.from(v)));
  }

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString('currency') ?? 'USD';
    _currency = Currency.fromCode(code);
    _defaultTipPercentage = prefs.getDouble('default_tip_percentage') ?? 18.0;
    _isDarkMode = prefs.getBool('dark_mode') ?? false;
    _hasSeenOnboarding = prefs.getBool('has_seen_onboarding') ?? false;
    _defaultPaymentApp = PaymentApp.fromId(prefs.getString('default_payment_app'));
    _zelleBankApp = ZelleBankApp.fromId(prefs.getString('zelle_bank_app'));
    _zelleCustomTarget = prefs.getString('zelle_custom_target');

    final handlesJson = prefs.getString('payment_handles');
    if (handlesJson != null && handlesJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(handlesJson) as Map<String, dynamic>;
        _paymentHandles = decoded.map(
          (k, v) => MapEntry(
            k.toLowerCase(),
            PersonPaymentHandles.fromJson(v as Map<String, dynamic>),
          ),
        );
      } catch (_) {
        _paymentHandles = {};
      }
    }

    final settledJson = prefs.getString('settled_history_entries');
    if (settledJson != null && settledJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(settledJson) as Map<String, dynamic>;
        _settledHistoryEntries = {};
        for (final entry in decoded.entries) {
          final id = int.tryParse(entry.key);
          if (id != null && entry.value is List) {
            _settledHistoryEntries[id] = (entry.value as List)
                .map((e) => e.toString().toLowerCase())
                .toSet();
          }
        }
      } catch (_) {
        _settledHistoryEntries = {};
      }
    }

    final mergesJson = prefs.getString('group_split_merges');
    if (mergesJson != null && mergesJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(mergesJson) as Map<String, dynamic>;
        _groupSplitMerges = {};
        for (final entry in decoded.entries) {
          final id = int.tryParse(entry.key);
          if (id != null && entry.value is Map) {
            final groupMap = <String, List<String>>{};
            for (final m in (entry.value as Map<String, dynamic>).entries) {
              if (m.value is List) {
                groupMap[m.key] = (m.value as List).map((e) => e.toString()).toList();
              }
            }
            if (groupMap.isNotEmpty) {
              _groupSplitMerges[id] = groupMap;
            }
          }
        }
      } catch (_) {
        _groupSplitMerges = {};
      }
    }

    _settingsLoaded = true;
    notifyListeners();
  }

  Future<void> setCurrency(Currency currency) async {
    _currency = currency;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currency', currency.code);
    notifyListeners();
  }

  Future<void> setDefaultTipPercentage(double percentage) async {
    _defaultTipPercentage = percentage;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('default_tip_percentage', percentage);
    notifyListeners();
  }

  Future<void> setDarkMode(bool enabled) async {
    _isDarkMode = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', enabled);
    notifyListeners();
  }

  void toggleDarkMode() => setDarkMode(!_isDarkMode);

  Future<void> setDefaultPaymentApp(PaymentApp app) async {
    _defaultPaymentApp = app;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('default_payment_app', app.id);
    notifyListeners();
  }

  Future<void> setZelleBankApp(ZelleBankApp bank, {String? customTarget}) async {
    _zelleBankApp = bank;
    if (customTarget != null) {
      final trimmed = customTarget.trim();
      _zelleCustomTarget = trimmed.isEmpty ? null : trimmed;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('zelle_bank_app', bank.id);
    if (_zelleCustomTarget != null) {
      await prefs.setString('zelle_custom_target', _zelleCustomTarget!);
    } else {
      await prefs.remove('zelle_custom_target');
    }
    notifyListeners();
  }

  Future<void> setPaymentHandles(
    String personName,
    PersonPaymentHandles handles,
  ) async {
    final key = _normalizeKey(personName);
    if (key.isEmpty) return;
    if (handles.isEmpty) {
      _paymentHandles.remove(key);
    } else {
      _paymentHandles[key] = handles;
    }
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      _paymentHandles.map((k, v) => MapEntry(k, v.toJson())),
    );
    await prefs.setString('payment_handles', encoded);
    notifyListeners();
  }

  Future<void> toggleHistoryPersonSettled(int historyId, String personName) async {
    final key = _normalizeKey(personName);
    final current = Set<String>.from(_settledHistoryEntries[historyId] ?? {});
    if (current.contains(key)) {
      current.remove(key);
    } else {
      current.add(key);
    }
    if (current.isEmpty) {
      _settledHistoryEntries.remove(historyId);
    } else {
      _settledHistoryEntries[historyId] = current;
    }
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      _settledHistoryEntries.map((k, v) => MapEntry(k.toString(), v.toList())),
    );
    await prefs.setString('settled_history_entries', encoded);
    notifyListeners();
  }

  Future<void> setHistorySettledPeople(
    int historyId,
    Iterable<String> people,
  ) async {
    final normalized = people.map(_normalizeKey).toSet();
    if (normalized.isEmpty) {
      _settledHistoryEntries.remove(historyId);
    } else {
      _settledHistoryEntries[historyId] = normalized;
    }
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      _settledHistoryEntries.map((k, v) => MapEntry(k.toString(), v.toList())),
    );
    await prefs.setString('settled_history_entries', encoded);
    notifyListeners();
  }

  Future<void> setGroupSplitMerges(
    int groupSplitId,
    Map<String, List<String>> merges,
  ) async {
    if (merges.isEmpty) {
      _groupSplitMerges.remove(groupSplitId);
    } else {
      _groupSplitMerges[groupSplitId] =
          merges.map((k, v) => MapEntry(k, List<String>.from(v)));
    }
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      _groupSplitMerges.map((k, v) => MapEntry(k.toString(), v)),
    );
    await prefs.setString('group_split_merges', encoded);
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    _hasSeenOnboarding = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_onboarding', true);
    notifyListeners();
  }
}

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/currency.dart';

class SettingsProvider extends ChangeNotifier {
  Currency _currency = Currency.USD;
  double _defaultTipPercentage = 18.0;
  bool _isDarkMode = false;
  bool _hasSeenOnboarding = false;
  bool _settingsLoaded = false;

  Currency get currency => _currency;
  String get currencySymbol => _currency.symbol;
  double get defaultTipPercentage => _defaultTipPercentage;
  bool get isDarkMode => _isDarkMode;
  bool get hasSeenOnboarding => _hasSeenOnboarding;
  bool get settingsLoaded => _settingsLoaded;

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString('currency') ?? 'USD';
    _currency = Currency.fromCode(code);
    _defaultTipPercentage = prefs.getDouble('default_tip_percentage') ?? 18.0;
    _isDarkMode = prefs.getBool('dark_mode') ?? false;
    _hasSeenOnboarding = prefs.getBool('has_seen_onboarding') ?? false;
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

  Future<void> completeOnboarding() async {
    _hasSeenOnboarding = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_onboarding', true);
    notifyListeners();
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'providers/settings_provider.dart';
import 'providers/receipt_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/history_provider.dart';

import 'screens/home_screen.dart';
import 'screens/review_items_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/select_profile_screen.dart';
import 'screens/assign_items_screen.dart';
import 'screens/tip_calculator_screen.dart';
import 'screens/summary_screen.dart';
import 'screens/history_screen.dart';
import 'screens/history_detail_screen.dart';
import 'screens/person_totals_screen.dart';
import 'screens/settings_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Enable edge-to-edge immersive mode so nav bar hides on scroll
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
  ));
  runApp(const BillSplitApp());
}

class BillSplitApp extends StatelessWidget {
  const BillSplitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsProvider()..loadSettings()),
        ChangeNotifierProvider(create: (_) => ReceiptProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()..loadProfiles()),
        ChangeNotifierProvider(create: (_) => HistoryProvider()..loadHistory()),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: 'Bill Split',
            debugShowCheckedModeBanner: false,
            themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            theme: ThemeData(
              colorSchemeSeed: const Color(0xFF4CAF50),
              useMaterial3: true,
              brightness: Brightness.light,
            ),
            darkTheme: ThemeData(
              colorSchemeSeed: const Color(0xFF4CAF50),
              useMaterial3: true,
              brightness: Brightness.dark,
            ),
            home: const HomeScreen(),
            routes: {
              '/review_items': (_) => const ReviewItemsScreen(),
              '/profiles': (_) => const ProfileScreen(),
              '/select_profile': (_) => const SelectProfileScreen(),
              '/assign_items': (_) => const AssignItemsScreen(),
              '/tip_calculator': (_) => const TipCalculatorScreen(),
              '/summary': (_) => const SummaryScreen(),
              '/history': (_) => const HistoryScreen(),
              '/history_detail': (_) => const HistoryDetailScreen(),
              '/person_totals': (_) => const PersonTotalsScreen(),
              '/settings': (_) => const SettingsScreen(),
            },
          );
        },
      ),
    );
  }
}

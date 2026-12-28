import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/settings_provider.dart';
import 'providers/receipt_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/history_provider.dart';
import 'providers/group_split_provider.dart';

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
import 'screens/group_splits_list_screen.dart';
import 'screens/group_split_create_screen.dart';
import 'screens/group_split_detail_screen.dart';
import 'screens/group_split_add_transaction_screen.dart';
import 'screens/welcome_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
        ChangeNotifierProvider(create: (_) => GroupSplitProvider()..loadGroupSplits()),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: 'Bill Split',
            debugShowCheckedModeBanner: false,
            themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            theme: _buildTheme(Brightness.light),
            darkTheme: _buildTheme(Brightness.dark),
            home: settings.settingsLoaded
                ? (settings.hasSeenOnboarding
                    ? const HomeScreen()
                    : const WelcomeScreen())
                : const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  ),
            routes: {
              '/home': (_) => const HomeScreen(),
              '/review_items': (_) => const ReviewItemsScreen(),
              '/profiles': (_) => const ProfileScreen(),
              '/select_profile': (_) => const SelectProfileScreen(),
              '/assign_items': (_) => const AssignItemsScreen(),
              '/tip_calculator': (_) => const TipCalculatorScreen(),
              '/summary': (_) => const SummaryScreen(),
              '/history': (_) => const HistoryScreen(),
              '/history_detail': (_) => const HistoryDetailScreen(),
              '/person_totals': (_) => const PersonTotalsScreen(),
              '/welcome': (_) => const WelcomeScreen(),
              '/settings': (_) => const SettingsScreen(),
              '/group_splits': (_) => const GroupSplitsListScreen(),
              '/group_split_create': (_) => const GroupSplitCreateScreen(),
              '/group_split_detail': (_) => const GroupSplitDetailScreen(),
              '/group_split_add_transaction': (_) => const GroupSplitAddTransactionScreen(),
            },
          );
        },
      ),
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF10B981),
      brightness: brightness,
    );
    return ThemeData(
      colorScheme: colorScheme,
      useMaterial3: true,
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.6),
          ),
        ),
        color: isDark ? colorScheme.surfaceContainerHigh : colorScheme.surface,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: ZoomPageTransitionsBuilder(),
          TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}

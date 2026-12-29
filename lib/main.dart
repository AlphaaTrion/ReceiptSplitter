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
import 'widgets/motion_widgets.dart';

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
            themeAnimationDuration: const Duration(milliseconds: 300),
            themeAnimationCurve: Curves.easeOutCubic,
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
      appBarTheme: AppBarTheme(
        scrolledUnderElevation: 0,
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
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
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: isDark ? 0.35 : 0.45),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: isDark ? 0.4 : 0.6),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 46),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          side: BorderSide(color: colorScheme.outlineVariant),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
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
          TargetPlatform.android: SmoothFadeSlidePageTransitionsBuilder(),
          TargetPlatform.iOS: SmoothFadeSlidePageTransitionsBuilder(),
          TargetPlatform.linux: SmoothFadeSlidePageTransitionsBuilder(),
        },
      ),
    );
  }
}

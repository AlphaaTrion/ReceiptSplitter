import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/motion_widgets.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const _pages = <_OnboardingPage>[
    _OnboardingPage(
      icon: null,
      useLogo: true,
      title: 'Welcome to Bill Split',
      description:
          'The easiest way to split receipts with friends. '
          'No accounts needed — everything stays on your device.',
    ),
    _OnboardingPage(
      icon: Icons.camera_alt,
      title: 'Scan Receipts',
      description:
          'Take a photo or upload a receipt image. '
          'Our OCR automatically extracts items and prices so you don\'t have to type anything.',
    ),
    _OnboardingPage(
      icon: Icons.people,
      title: 'Assign Items',
      description:
          'Tap to assign each item to the people who shared it. '
          'Tax and tip are split proportionally — everyone pays their fair share.',
    ),
    _OnboardingPage(
      icon: Icons.group,
      title: 'Manage Profiles',
      description:
          'Save your frequent groups as profiles (e.g., "Roommates", "Friday Crew"). '
          'Quickly select a profile instead of re-entering names every time.',
    ),
    _OnboardingPage(
      icon: Icons.group_work,
      title: 'Group Splits',
      description:
          'Keep a running tab across multiple meals or outings. '
          'Add transactions from receipts or manually, and see who owes who at any time.',
    ),
    _OnboardingPage(
      icon: Icons.share,
      title: 'Share & Export',
      description:
          'Share a PDF summary of any group split, or export the data '
          'so a friend can import it into their own app.',
    ),
    _OnboardingPage(
      icon: Icons.history,
      title: 'History & More',
      description:
          'Every split is saved to your history. Use the Tip Calculator for quick math, '
          'or Manual Entry when you don\'t have a receipt. Customize currency and theme in Settings.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNext() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _completeOnboarding() {
    context.read<SettingsProvider>().completeOnboarding();
    Navigator.pushReplacementNamed(context, '/home');
  }

  @override
  Widget build(BuildContext context) {
    final isLastPage = _currentPage == _pages.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Skip button
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: _completeOnboarding,
                child: const Text('Skip'),
              ),
            ),
            // Pages
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  final page = _pages[index];
                  final primary = Theme.of(context).colorScheme.primary;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        StaggeredFadeSlide(
                          key: ValueKey('icon-$index'),
                          index: 0,
                          child: Container(
                            width: 148,
                            height: 148,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  primary.withValues(alpha: 0.22),
                                  primary.withValues(alpha: 0.03),
                                ],
                              ),
                              border: Border.all(
                                color: primary.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Center(
                              child: page.useLogo
                                  ? Image.asset('assets/app_logo.png', height: 96)
                                  : Icon(
                                      page.icon,
                                      size: 72,
                                      color: primary,
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                        StaggeredFadeSlide(
                          key: ValueKey('title-$index'),
                          index: 1,
                          child: Text(
                            page.title,
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 14),
                        StaggeredFadeSlide(
                          key: ValueKey('desc-$index'),
                          index: 2,
                          child: Text(
                            page.description,
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  height: 1.45,
                                ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            // Page indicators
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _pages.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: index == _currentPage ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: index == _currentPage
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
            // Bottom buttons
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 0, 32, 24),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: _onNext,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      isLastPage ? 'Get Started' : 'Next',
                      key: ValueKey(isLastPage),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPage {
  final IconData? icon;
  final bool useLogo;
  final String title;
  final String description;

  const _OnboardingPage({
    this.icon,
    this.useLogo = false,
    required this.title,
    required this.description,
  });
}

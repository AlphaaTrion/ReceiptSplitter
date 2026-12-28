import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/receipt_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/motion_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bill Split', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: false,
        actions: [
          IconButton(
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              transitionBuilder: (child, anim) => RotationTransition(
                turns: Tween<double>(begin: 0.75, end: 1.0).animate(anim),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: Icon(
                settings.isDarkMode ? Icons.light_mode : Icons.dark_mode,
                key: ValueKey(settings.isDarkMode),
              ),
            ),
            onPressed: () => settings.toggleDarkMode(),
            tooltip: settings.isDarkMode ? 'Light Mode' : 'Dark Mode',
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            children: [
              StaggeredFadeSlide(
                index: 0,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            cs.primary.withValues(alpha: isDark ? 0.25 : 0.16),
                            cs.primary.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                      child: Image.asset('assets/app_logo.png', height: 112),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Split Your Bill',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.5,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Take a photo or upload a receipt to get started',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              // Row 1: Take Photo, Upload Photo
              Row(
                children: [
                  Expanded(
                    child: StaggeredFadeSlide(
                      index: 1,
                      child: _ActionCard(
                        icon: Icons.camera_alt_rounded,
                        title: 'Take Photo',
                        accentColor: const Color(0xFF10B981),
                        onTap: () => _processImage(context, ImageSource.camera),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: StaggeredFadeSlide(
                      index: 2,
                      child: _ActionCard(
                        icon: Icons.photo_library_rounded,
                        title: 'Upload Photo',
                        accentColor: const Color(0xFF06B6D4),
                        onTap: () => _processImage(context, ImageSource.gallery),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Row 2: Manage Profiles, Group Splits
              Row(
                children: [
                  Expanded(
                    child: StaggeredFadeSlide(
                      index: 3,
                      child: _ActionCard(
                        icon: Icons.group_rounded,
                        title: 'Manage Profiles',
                        accentColor: const Color(0xFF8B5CF6),
                        onTap: () => Navigator.pushNamed(context, '/profiles'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: StaggeredFadeSlide(
                      index: 4,
                      child: _ActionCard(
                        icon: Icons.group_work_rounded,
                        title: 'Group Splits',
                        accentColor: const Color(0xFFF59E0B),
                        onTap: () => Navigator.pushNamed(context, '/group_splits'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Row 3: Tip Calculator, Manual Entry
              Row(
                children: [
                  Expanded(
                    child: StaggeredFadeSlide(
                      index: 5,
                      child: _ActionCard(
                        icon: Icons.calculate_rounded,
                        title: 'Tip Calculator',
                        accentColor: const Color(0xFFEC4899),
                        onTap: () => Navigator.pushNamed(context, '/tip_calculator',
                            arguments: {'standalone': true}),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: StaggeredFadeSlide(
                      index: 6,
                      child: _ActionCard(
                        icon: Icons.edit_note_rounded,
                        title: 'Manual Entry',
                        accentColor: const Color(0xFF3B82F6),
                        onTap: () {
                          context.read<ReceiptProvider>().reset();
                          Navigator.pushNamed(context, '/review_items');
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Row 4: Split History, Settings
              Row(
                children: [
                  Expanded(
                    child: StaggeredFadeSlide(
                      index: 7,
                      child: _ActionCard(
                        icon: Icons.history_rounded,
                        title: 'Split History',
                        accentColor: const Color(0xFF14B8A6),
                        onTap: () => Navigator.pushNamed(context, '/history'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: StaggeredFadeSlide(
                      index: 8,
                      child: _ActionCard(
                        icon: Icons.settings_rounded,
                        title: 'Settings',
                        accentColor: const Color(0xFF64748B),
                        onTap: () => Navigator.pushNamed(context, '/settings'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  void _processImage(BuildContext context, ImageSource source) async {
    final receiptProvider = context.read<ReceiptProvider>();
    receiptProvider.reset();
    await receiptProvider.processImage(source);
    if (!context.mounted) return;
    if (receiptProvider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(receiptProvider.errorMessage!)),
      );
    } else if (receiptProvider.items.isNotEmpty || receiptProvider.tax > 0) {
      Navigator.pushNamed(context, '/review_items');
    } else if (!receiptProvider.isProcessing && receiptProvider.receiptImagePath != null) {
      // Image was selected but nothing was recognized
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Receipt Not Recognized'),
          content: const Text(
            'We could not extract any items from this photo. '  
            'Please try a clearer photo or use manual entry.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _processImage(context, ImageSource.camera);
              },
              child: const Text('Take Another Photo'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _processImage(context, ImageSource.gallery);
              },
              child: const Text('Upload Photo'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                receiptProvider.reset();
                Navigator.pushNamed(context, '/review_items');
              },
              child: const Text('Manual Entry'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
    }
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color accentColor;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TactileMotionCard(
      height: 124,
      accentColor: accentColor,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: isDark ? 0.2 : 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: accentColor.withValues(alpha: isDark ? 0.35 : 0.2),
              ),
            ),
            child: Icon(icon, size: 26, color: accentColor),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

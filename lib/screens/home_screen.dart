import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/receipt_provider.dart';
import '../providers/settings_provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bill Split', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: false,
        actions: [
          IconButton(
            icon: Icon(settings.isDarkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => settings.toggleDarkMode(),
            tooltip: settings.isDarkMode ? 'Light Mode' : 'Dark Mode',
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
          children: [
            Image.asset('assets/app_logo.png', height: 120),
            const SizedBox(height: 16),
            Text('Split Your Bill',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text('Take a photo or upload a receipt to get started',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                textAlign: TextAlign.center),
            const SizedBox(height: 40),
            // Row 1: Take Photo, Upload Photo
            Row(
              children: [
                Expanded(
                  child: _ActionCard(
                    icon: Icons.camera_alt,
                    title: 'Take Photo',
                    onTap: () => _processImage(context, ImageSource.camera),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _ActionCard(
                    icon: Icons.photo_library,
                    title: 'Upload Photo',
                    onTap: () => _processImage(context, ImageSource.gallery),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Row 2: Manage Profiles, Group Splits
            Row(
              children: [
                Expanded(
                  child: _ActionCard(
                    icon: Icons.group,
                    title: 'Manage Profiles',
                    onTap: () => Navigator.pushNamed(context, '/profiles'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _ActionCard(
                    icon: Icons.group_work,
                    title: 'Group Splits',
                    onTap: () => Navigator.pushNamed(context, '/group_splits'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Row 3: Tip Calculator, Manual Entry
            Row(
              children: [
                Expanded(
                  child: _ActionCard(
                    icon: Icons.calculate,
                    title: 'Tip Calculator',
                    onTap: () => Navigator.pushNamed(context, '/tip_calculator',
                        arguments: {'standalone': true}),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _ActionCard(
                    icon: Icons.edit_note,
                    title: 'Manual Entry',
                    onTap: () {
                      context.read<ReceiptProvider>().reset();
                      Navigator.pushNamed(context, '/review_items');
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Row 4: Split History, Settings
            Row(
              children: [
                Expanded(
                  child: _ActionCard(
                    icon: Icons.history,
                    title: 'Split History',
                    onTap: () => Navigator.pushNamed(context, '/history'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _ActionCard(
                    icon: Icons.settings,
                    title: 'Settings',
                    onTap: () => Navigator.pushNamed(context, '/settings'),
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
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 130,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 12),
              Text(title,
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

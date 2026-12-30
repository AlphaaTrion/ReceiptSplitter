import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import '../providers/group_split_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/settings_provider.dart';
import '../models/group_split.dart';
import '../models/group_split_transaction.dart';
import '../models/profile.dart';
import '../services/group_split_share_service.dart';
import '../widgets/motion_widgets.dart';

class GroupSplitsListScreen extends StatefulWidget {
  const GroupSplitsListScreen({super.key});

  @override
  State<GroupSplitsListScreen> createState() => _GroupSplitsListScreenState();
}

class _GroupSplitsListScreenState extends State<GroupSplitsListScreen> {
  @override
  void initState() {
    super.initState();
    context.read<GroupSplitProvider>().loadGroupSplits();
  }

  @override
  Widget build(BuildContext context) {
    final groupSplitProvider = context.watch<GroupSplitProvider>();
    final profileProvider = context.watch<ProfileProvider>();
    final settings = context.watch<SettingsProvider>();
    final cs = settings.currencySymbol;
    final groupSplits = groupSplitProvider.groupSplits;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Group Splits'),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download),
            onPressed: () => _importGroupSplit(context),
            tooltip: 'Import Group Split',
          ),
        ],
      ),
      body: SafeArea(
        child: groupSplits.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.group_work_outlined,
                          size: 80,
                          color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.5)),
                      const SizedBox(height: 16),
                      Text('No Group Splits Yet',
                          style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 8),
                      Text(
                        'Create a group split to keep a running tab with friends.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: () => _navigateToCreate(context),
                        icon: const Icon(Icons.add),
                        label: const Text('Create Group Split'),
                      ),
                    ],
                  ),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: groupSplits.length,
                itemBuilder: (context, index) {
                  final gs = groupSplits[index];
                  final profile = profileProvider.profiles
                      .where((p) => p.id == gs.profileId)
                      .firstOrNull;
                  final summary = groupSplitProvider.getSummary(gs.id);
                  final merges = gs.id != null
                      ? settings.getGroupSplitMerges(gs.id!)
                      : const <String, List<String>>{};
                  final isSettled = summary?.isSettledWithMerges(
                        profile?.members ?? const [],
                        merges,
                      ) ??
                      false;
                  final totalSpend = summary?.totalSpend ?? 0.0;
                  final expenseCount = summary?.expenseCount ?? 0;
                  final dateStr = DateFormat.yMMMd()
                      .format(DateTime.fromMillisecondsSinceEpoch(gs.updatedAt));
                  return StaggeredFadeSlide(
                    index: index,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TactileMotionCard(
                        accentColor: isSettled
                            ? const Color(0xFF10B981)
                            : const Color(0xFFF59E0B),
                        padding: const EdgeInsets.all(16),
                        onTap: () {
                          Navigator.pushNamed(context, '/group_split_detail',
                              arguments: gs.id);
                        },
                        onLongPress: () => _showDeleteConfirmation(context, gs),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: isSettled
                                  ? Colors.green.withValues(alpha: 0.16)
                                  : Theme.of(context).colorScheme.primaryContainer,
                              radius: 24,
                              child: Icon(
                                isSettled ? Icons.check_circle : Icons.group_work,
                                color: isSettled
                                    ? Colors.green
                                    : Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          gs.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      if (isSettled) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.green.withValues(alpha: 0.14),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.check_circle,
                                                  size: 12, color: Colors.green),
                                              SizedBox(width: 3),
                                              Text(
                                                'Settled',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.green,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    profile != null
                                        ? 'Profile: ${profile.name}'
                                        : 'Profile deleted',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  Text(
                                    expenseCount > 0
                                        ? '$expenseCount ${expenseCount == 1 ? 'expense' : 'expenses'}  •  Updated $dateStr'
                                        : 'Updated $dateStr',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$cs${totalSpend.toStringAsFixed(2)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: isSettled
                                            ? Colors.green
                                            : Theme.of(context).colorScheme.primary,
                                      ),
                                ),
                                Text(
                                  'total',
                                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 4),
                            Icon(Icons.chevron_right,
                                color: Theme.of(context).colorScheme.onSurfaceVariant),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
      floatingActionButton: groupSplits.isNotEmpty
          ? FloatingActionButton(
              onPressed: () => _navigateToCreate(context),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  void _navigateToCreate(BuildContext context) {
    Navigator.pushNamed(context, '/group_split_create');
  }

  void _showDeleteConfirmation(BuildContext context, GroupSplit gs) {
    final provider = context.read<GroupSplitProvider>();
    final messenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Group Split?'),
        content: Text(
            'Are you sure you want to delete "${gs.name}" and all of its transactions?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final snapshot = await provider.deleteGroupSplit(gs.id!);
              if (snapshot == null) return;
              messenger.clearSnackBars();
              messenger.showSnackBar(
                SnackBar(
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 6),
                  content: Text('Deleted "${gs.name}"'),
                  action: SnackBarAction(
                    label: 'Undo',
                    onPressed: () {
                      provider.restoreGroupSplit(snapshot);
                    },
                  ),
                ),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _importGroupSplit(BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
      );
      if (result == null || result.files.isEmpty) return;

      final filePath = result.files.single.path;
      if (filePath == null) return;

      final file = File(filePath);
      final jsonStr = await file.readAsString();

      final data = GroupSplitShareService.parseImportFile(jsonStr);
      if (data == null) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid import file. Please select a valid .billsplit file.')),
        );
        return;
      }

      if (!context.mounted) return;

      final gsData = data['groupSplit'] as Map<String, dynamic>;
      final txnList = data['transactions'] as List<dynamic>;
      final importName = gsData['name'] as String;
      final importMembers = (gsData['members'] as List<dynamic>).map((e) => e as String).toList();
      final importProfileName = gsData['profileName'] as String;

      // Deduplicate name
      final groupSplitProvider = context.read<GroupSplitProvider>();
      final existingNames = groupSplitProvider.groupSplits.map((gs) => gs.name).toList();
      final dedupedName = GroupSplitShareService.getDeduplicatedName(importName, existingNames);

      // Find or create profile
      final profileProvider = context.read<ProfileProvider>();
      var matchingProfile = profileProvider.profiles.where((p) =>
          p.name == importProfileName &&
          p.members.length == importMembers.length &&
          p.members.every((m) => importMembers.contains(m))
      ).firstOrNull;

      if (matchingProfile == null) {
        // Create a new profile for the import
        await profileProvider.addProfile(
          Profile(name: importProfileName, members: importMembers),
        );
        matchingProfile = profileProvider.profiles.where((p) =>
            p.name == importProfileName
        ).firstOrNull;
      }

      if (matchingProfile == null) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error creating profile for import.')),
        );
        return;
      }

      // Create the group split
      final newGs = GroupSplit(
        name: dedupedName,
        profileId: matchingProfile.id!,
      );
      final gsId = await groupSplitProvider.addGroupSplit(newGs);

      // Add transactions
      for (final txnData in txnList) {
        final txnMap = txnData as Map<String, dynamic>;
        final sharesList = (txnMap['shares'] as List<dynamic>).map((s) {
          final shareMap = s as Map<String, dynamic>;
          return GroupSplitTransactionShare(
            transactionId: 0,
            personName: shareMap['personName'] as String,
            owedAmount: (shareMap['owedAmount'] as num).toDouble(),
            paidAmount: (shareMap['paidAmount'] as num).toDouble(),
          );
        }).toList();

        final txn = GroupSplitTransaction(
          groupSplitId: gsId,
          description: txnMap['description'] as String,
          totalAmount: (txnMap['totalAmount'] as num).toDouble(),
          payerPersonName: txnMap['payerPersonName'] as String,
          createdAt: txnMap['createdAt'] as int?,
          sourceType: TransactionSourceType.fromDbString(txnMap['sourceType'] as String?),
          shares: sharesList,
        );
        await groupSplitProvider.addTransaction(txn);
      }

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Imported "$dedupedName" with ${txnList.length} transactions!')),
      );

      // Navigate to the imported group split
      Navigator.pushNamed(context, '/group_split_detail', arguments: gsId);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error importing: $e')),
      );
    }
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/group_split_provider.dart';
import '../providers/profile_provider.dart';
import '../models/group_split.dart';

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
    final groupSplits = groupSplitProvider.groupSplits;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Group Splits'),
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
                  final dateStr = DateFormat.yMMMd()
                      .format(DateTime.fromMillisecondsSinceEpoch(gs.updatedAt));
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        Navigator.pushNamed(context, '/group_split_detail',
                            arguments: gs.id);
                      },
                      onLongPress: () => _showDeleteConfirmation(context, gs),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor:
                                  Theme.of(context).colorScheme.primaryContainer,
                              radius: 24,
                              child: Icon(Icons.group_work,
                                  color: Theme.of(context).colorScheme.primary),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(gs.name,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  Text(
                                    profile != null
                                        ? 'Profile: ${profile.name}'
                                        : 'Profile deleted',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  Text('Updated $dateStr',
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                          )),
                                ],
                              ),
                            ),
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
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Group Split?'),
        content: Text(
            'Are you sure you want to delete "${gs.name}"? This will delete all transactions in this group split. This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              context.read<GroupSplitProvider>().deleteGroupSplit(gs.id!);
              Navigator.pop(ctx);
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
}

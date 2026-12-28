import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/group_split_provider.dart';
import '../providers/profile_provider.dart';
import '../models/group_split.dart';
import '../models/profile.dart';
import '../widgets/motion_widgets.dart';
import '../widgets/person_avatar.dart';

class GroupSplitCreateScreen extends StatefulWidget {
  const GroupSplitCreateScreen({super.key});

  @override
  State<GroupSplitCreateScreen> createState() => _GroupSplitCreateScreenState();
}

class _GroupSplitCreateScreenState extends State<GroupSplitCreateScreen> {
  final _nameController = TextEditingController();
  Profile? _selectedProfile;
  bool _isEditing = false;
  GroupSplit? _editingGroupSplit;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(() => setState(() {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is GroupSplit && !_isEditing) {
      _isEditing = true;
      _editingGroupSplit = args;
      _nameController.text = args.name;
      final profiles = context.read<ProfileProvider>().profiles;
      _selectedProfile = profiles.where((p) => p.id == args.profileId).firstOrNull;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _showCreateProfileDialog() {
    final nameCtrl = TextEditingController();
    final membersCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Group Name',
                hintText: 'e.g., Friday Crew',
              ),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: membersCtrl,
              decoration: const InputDecoration(
                labelText: 'Members (comma separated)',
                hintText: 'e.g., Alice, Bob, Charlie',
              ),
              textCapitalization: TextCapitalization.words,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              final members = membersCtrl.text
                  .split(',')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
              if (name.isEmpty || members.isEmpty) return;
              final profileProvider = context.read<ProfileProvider>();
              profileProvider.addProfile(
                Profile(name: name, members: members),
              );
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Profile "$name" created!')),
              );
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profiles = context.watch<ProfileProvider>().sortedProfiles;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Group Split' : 'New Group Split'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Group Split Name',
                  hintText: 'e.g., "Spring Break Trip"',
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 24),
              Text('Select Profile',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _showCreateProfileDialog,
                icon: const Icon(Icons.add),
                label: const Text('Create New Profile'),
              ),
              const SizedBox(height: 8),
              if (profiles.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: const Text('No profiles yet. Create one above to get started.'),
                  ),
                )
              else
                ...profiles.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final profile = entry.value;
                  final isSelected = _selectedProfile?.id == profile.id;
                  return StaggeredFadeSlide(
                    index: idx,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TactileMotionCard(
                        accentColor: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.outlineVariant,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        onTap: () => setState(() => _selectedProfile = profile),
                        child: Row(
                          children: [
                            PersonAvatar(name: profile.name, size: 40, fontSize: 16),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        profile.name,
                                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      if (profile.isFavorite) ...[
                                        const SizedBox(width: 4),
                                        const Icon(Icons.favorite,
                                            size: 14, color: Color(0xFFEF4444)),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    profile.members.join(', '),
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                                        ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              isSelected
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              color: isSelected
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).colorScheme.outline,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _canSave() ? _save : null,
                icon: Icon(_isEditing ? Icons.save : Icons.check),
                label: Text(_isEditing ? 'Save Changes' : 'Create Group Split'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  bool _canSave() {
    return _nameController.text.trim().isNotEmpty && _selectedProfile != null;
  }

  void _save() async {
    final name = _nameController.text.trim();
    final provider = context.read<GroupSplitProvider>();

    if (_isEditing && _editingGroupSplit != null) {
      final updated = _editingGroupSplit!.copyWith(
        name: name,
        profileId: _selectedProfile!.id!,
      );
      await provider.updateGroupSplit(updated);
      if (!mounted) return;
      Navigator.pop(context);
    } else {
      final gs = GroupSplit(
        name: name,
        profileId: _selectedProfile!.id!,
      );
      final id = await provider.addGroupSplit(gs);
      if (!mounted) return;
      Navigator.pop(context);
      Navigator.pushNamed(context, '/group_split_detail', arguments: id);
    }
  }
}

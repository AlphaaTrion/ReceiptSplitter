import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/profile_provider.dart';
import '../providers/receipt_provider.dart';
import '../models/profile.dart';
import '../widgets/motion_widgets.dart';
import '../widgets/person_avatar.dart';

class SelectProfileScreen extends StatefulWidget {
  const SelectProfileScreen({super.key});

  @override
  State<SelectProfileScreen> createState() => _SelectProfileScreenState();
}

class _SelectProfileScreenState extends State<SelectProfileScreen> {
  bool _useQuickGroup = true;
  Profile? _selectedProfile;
  final _groupNameCtrl = TextEditingController(text: 'Quick Group');
  final _personCtrl = TextEditingController();
  List<String> _quickMembers = ['Self'];

  @override
  void dispose() {
    _groupNameCtrl.dispose();
    _personCtrl.dispose();
    super.dispose();
  }

  void _addPerson() {
    final name = _personCtrl.text.trim();
    if (name.isNotEmpty && !_quickMembers.contains(name)) {
      setState(() {
        _quickMembers.add(name);
        _personCtrl.clear();
      });
    }
  }

  void _removePerson(String name) {
    setState(() => _quickMembers.remove(name));
  }

  void _continue() {
    final receipt = context.read<ReceiptProvider>();
    if (_useQuickGroup) {
      if (_quickMembers.length < 2) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Add at least 2 people to split')),
        );
        return;
      }
      receipt.setPeople(_quickMembers);
      receipt.setGroupName(_groupNameCtrl.text.trim().isEmpty ? 'Quick Group' : _groupNameCtrl.text.trim());
    } else if (_selectedProfile != null) {
      receipt.setPeople(_selectedProfile!.members);
      receipt.setGroupName(_selectedProfile!.name);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a profile first')),
      );
      return;
    }
    Navigator.pushNamed(context, '/assign_items');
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
              context.read<ProfileProvider>().addProfile(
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

  void _saveAsProfile() {
    final name = _groupNameCtrl.text.trim();
    if (name.isEmpty || _quickMembers.length < 2) return;
    showDialog(
      context: context,
      builder: (ctx) {
        final profileNameCtrl = TextEditingController(text: name);
        return AlertDialog(
          title: const Text('Save as Profile'),
          content: TextField(
            controller: profileNameCtrl,
            decoration: const InputDecoration(labelText: 'Profile Name'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                final pName = profileNameCtrl.text.trim();
                if (pName.isNotEmpty) {
                  context.read<ProfileProvider>().addProfile(
                    Profile(name: pName, members: List.from(_quickMembers)),
                  );
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Profile "$pName" saved!')),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profiles = context.watch<ProfileProvider>().sortedProfiles;

    return Scaffold(
      appBar: AppBar(title: const Text('Select Group')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Quick Group'), icon: Icon(Icons.flash_on)),
                ButtonSegment(value: false, label: Text('Saved Profile'), icon: Icon(Icons.group)),
              ],
              selected: {_useQuickGroup},
              onSelectionChanged: (s) => setState(() => _useQuickGroup = s.first),
            ),
            const SizedBox(height: 20),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: _useQuickGroup
                  ? Column(
                      key: const ValueKey('quick'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _groupNameCtrl,
                          decoration: const InputDecoration(labelText: 'Group Name'),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _personCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Add Person',
                                  hintText: 'Enter name',
                                ),
                                textCapitalization: TextCapitalization.words,
                                onSubmitted: (_) => _addPerson(),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.icon(
                              onPressed: _addPerson,
                              icon: const Icon(Icons.add),
                              label: const Text('Add'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _quickMembers
                              .map((name) => Chip(
                                    avatar: PersonAvatar(name: name, size: 24, fontSize: 10),
                                    label: Text(name),
                                    onDeleted: () => _removePerson(name),
                                  ))
                              .toList(),
                        ),
                        if (_quickMembers.length >= 2) ...[
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            onPressed: _saveAsProfile,
                            icon: const Icon(Icons.save),
                            label: const Text('Save as Profile & Continue'),
                          ),
                        ],
                      ],
                    )
                  : Column(
                      key: const ValueKey('saved'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (profiles.isEmpty)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                children: [
                                  const Text('No saved profiles yet.'),
                                  const SizedBox(height: 12),
                                  OutlinedButton.icon(
                                    onPressed: () => _showCreateProfileDialog(),
                                    icon: const Icon(Icons.add),
                                    label: const Text('Create New Profile'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else ...[
                          OutlinedButton.icon(
                            onPressed: () => _showCreateProfileDialog(),
                            icon: const Icon(Icons.add),
                            label: const Text('Create New Profile'),
                          ),
                          const SizedBox(height: 12),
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
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 10),
                                  onTap: () => setState(() => _selectedProfile = profile),
                                  child: Row(
                                    children: [
                                      PersonAvatar(
                                          name: profile.name, size: 40, fontSize: 16),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              profile.name,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleSmall
                                                  ?.copyWith(fontWeight: FontWeight.w700),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              profile.members.join(', '),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (profile.isFavorite)
                                        const Padding(
                                          padding: EdgeInsets.only(right: 6),
                                          child: Icon(Icons.favorite,
                                              color: Color(0xFFEF4444), size: 16),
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
                        ],
                      ],
                    ),
            ),

            const SizedBox(height: 24),

            // Continue button (inline in scrollable content)
            FilledButton.icon(
              onPressed: _continue,
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Continue'),
            ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

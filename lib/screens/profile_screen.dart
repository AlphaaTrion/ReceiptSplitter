import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/profile_provider.dart';
import '../models/profile.dart';
import '../widgets/person_avatar.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<ProfileProvider>();
    final profiles = profileProvider.sortedProfiles;

    return Scaffold(
      appBar: AppBar(title: const Text('Manage Profiles')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showProfileDialog(context, profileProvider),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: profiles.isEmpty
            ? const Center(child: Text('No profiles yet. Tap + to create one.'))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
              itemCount: profiles.length,
              itemBuilder: (context, index) {
                final profile = profiles[index];
                return _ProfileCard(
                  profile: profile,
                  onEdit: () => _showProfileDialog(context, profileProvider, profile: profile),
                  onDelete: () => profileProvider.deleteProfile(profile.id!),
                  onToggleFavorite: () => profileProvider.toggleFavorite(profile),
                );
                },
              ),
      ),
    );
  }

  void _showProfileDialog(BuildContext context, ProfileProvider provider, {Profile? profile}) {
    final nameCtrl = TextEditingController(text: profile?.name ?? '');
    final membersCtrl = TextEditingController(text: profile?.members.join(', ') ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(profile != null ? 'Edit Profile' : 'New Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Group Name', hintText: 'e.g., Friday Crew'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: membersCtrl,
              decoration: const InputDecoration(
                labelText: 'Members (comma separated)',
                hintText: 'e.g., Alice, Bob, Charlie',
              ),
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
              if (profile != null) {
                provider.updateProfile(profile.copyWith(name: name, members: members));
              } else {
                provider.addProfile(Profile(name: name, members: members));
              }
              Navigator.pop(ctx);
            },
            child: Text(profile != null ? 'Update' : 'Create'),
          ),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  final Profile profile;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleFavorite;

  const _ProfileCard({
    required this.profile,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Stack(
          children: [
            PersonAvatar(name: profile.name, size: 44, fontSize: 18),
            if (profile.isFavorite)
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  padding: const EdgeInsets.all(1),
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.favorite, color: Colors.red, size: 14),
                ),
              ),
          ],
        ),
        title: Text(profile.name),
        subtitle: Text('${profile.members.length} members: ${profile.members.join(', ')}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(profile.isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: profile.isFavorite ? Colors.red : null),
              onPressed: onToggleFavorite,
            ),
            IconButton(icon: const Icon(Icons.edit, size: 20), onPressed: onEdit),
            IconButton(icon: const Icon(Icons.delete, size: 20), onPressed: onDelete),
          ],
        ),
      ),
    );
  }
}

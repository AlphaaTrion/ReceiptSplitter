import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/profile_provider.dart';
import '../models/profile.dart';
import '../widgets/motion_widgets.dart';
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
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.groups_outlined,
                        size: 56,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No profiles yet',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Save frequent groups to split receipts faster.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: profiles.length,
                itemBuilder: (context, index) {
                  final profile = profiles[index];
                  return StaggeredFadeSlide(
                    index: index,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ProfileCard(
                        profile: profile,
                        onEdit: () => _showProfileDialog(context, profileProvider, profile: profile),
                        onDelete: () => profileProvider.deleteProfile(profile.id!),
                        onToggleFavorite: () => profileProvider.toggleFavorite(profile),
                      ),
                    ),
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
    final cs = Theme.of(context).colorScheme;
    return TactileMotionCard(
      accentColor: profile.isFavorite ? const Color(0xFFEF4444) : cs.primary,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      onTap: onEdit,
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              PersonAvatar(name: profile.name, size: 44, fontSize: 18),
              if (profile.isFavorite)
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.favorite, color: Color(0xFFEF4444), size: 13),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.name,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${profile.members.length} members: ${profile.members.join(', ')}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
              child: Icon(
                profile.isFavorite ? Icons.favorite : Icons.favorite_border,
                key: ValueKey(profile.isFavorite),
                color: profile.isFavorite ? const Color(0xFFEF4444) : cs.onSurfaceVariant,
                size: 20,
              ),
            ),
            onPressed: onToggleFavorite,
          ),
          IconButton(
            icon: Icon(Icons.delete_outline, size: 20, color: cs.onSurfaceVariant),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

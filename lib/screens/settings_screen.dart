import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../core/constants.dart';
import '../providers/app_providers.dart';
import '../widgets/tag_chip.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    // Fix 2: Load profile from Firestore on settings open
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadFromFirestore());
  }

  Future<void> _loadFromFirestore() async {
    setState(() => _loading = true);
    await ref.read(userProfileProvider.notifier).loadFromFirestore();
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Show Gender Toggle
                _SettingsCard(
                  child: SwitchListTile(
                    title: const Text(
                      'Show Gender to Others',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 15,
                      ),
                    ),
                    subtitle: const Text(
                      'Your gender will be visible in chat',
                      style: TextStyle(fontSize: 13, color: KindredTheme.textSecondary),
                    ),
                    value: profile.showGender,
                    activeColor: KindredTheme.primary,
                    onChanged: (v) {
                      ref.read(userProfileProvider.notifier).update(
                            profile.copyWith(showGender: v),
                          );
                    },
                  ),
                ),
                const SizedBox(height: 12),

                // Change Gender
                _SettingsCard(
                  child: _EditSection(
                    title: 'Change Gender',
                    subtitle: 'Update your gender identity',
                    icon: Icons.wc_rounded,
                    onTap: () => _showGenderEditor(context, profile),
                  ),
                ),
                const SizedBox(height: 8),

                // Edit About You
                _SettingsCard(
                  child: _EditSection(
                    title: 'About You',
                    subtitle: 'Edit your personality and profession tags',
                    icon: Icons.person_outline_rounded,
                    onTap: () => _showTagEditor(
                      context,
                      title: 'About You',
                      groups: kAboutTagGroups,
                      selected: profile.aboutTags,
                      onSave: (tags) {
                        ref.read(userProfileProvider.notifier).update(
                              profile.copyWith(aboutTags: tags),
                            );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Edit Interests
                _SettingsCard(
                  child: _EditSection(
                    title: 'Edit Interests',
                    subtitle: 'What topics interest you?',
                    icon: Icons.favorite_outline_rounded,
                    onTap: () => _showTagEditor(
                      context,
                      title: 'Interests',
                      groups: kInterestTagGroups,
                      selected: profile.interestTags,
                      onSave: (tags) {
                        ref.read(userProfileProvider.notifier).update(
                              profile.copyWith(interestTags: tags),
                            );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Edit Looking For
                _SettingsCard(
                  child: _EditSection(
                    title: 'Edit Looking For',
                    subtitle: 'What are you hoping to find?',
                    icon: Icons.search_rounded,
                    onTap: () => _showLookingForEditor(
                      context,
                      selected: profile.lookingForTags,
                      onSave: (tags) {
                        ref.read(userProfileProvider.notifier).update(
                              profile.copyWith(lookingForTags: tags),
                            );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Privacy Policy
                _SettingsCard(
                  child: _EditSection(
                    title: 'Privacy Policy',
                    subtitle: 'Read our privacy practices',
                    icon: Icons.privacy_tip_outlined,
                    onTap: () async {
                      // TODO: Replace with your actual hosted privacy policy URL before publishing
                      const privacyPolicyUrl =
                          'https://kindred-app.github.io/privacy-policy';
                      final uri = Uri.parse(privacyPolicyUrl);
                      if (await canLaunchUrl(uri)) {
                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                      } else {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Could not open Privacy Policy. Please try again later.'),
                            ),
                          );
                        }
                      }
                    },
                  ),
                ),
              ],
            ),
    );
  }

  void _showGenderEditor(BuildContext context, UserProfile profile) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _GenderEditorSheet(
        current: profile.gender,
        onSelect: (gender) {
          ref.read(userProfileProvider.notifier).update(
                profile.copyWith(gender: gender),
              );
          Navigator.of(ctx).pop();
        },
      ),
    );
  }

  void _showTagEditor(
    BuildContext context, {
    required String title,
    required Map<String, List<String>> groups,
    required List<String> selected,
    required ValueChanged<List<String>> onSave,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _TagEditorSheet(
        title: title,
        groups: groups,
        initial: selected,
        onSave: (tags) {
          onSave(tags);
          Navigator.of(ctx).pop();
        },
      ),
    );
  }

  void _showLookingForEditor(
    BuildContext context, {
    required List<String> selected,
    required ValueChanged<List<String>> onSave,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _LookingForEditorSheet(
        initial: selected,
        onSave: (tags) {
          onSave(tags);
          Navigator.of(ctx).pop();
        },
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final Widget child;
  const _SettingsCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: KindredTheme.background,
        borderRadius: KindredTheme.radiusMedium,
        boxShadow: KindredTheme.cardShadow,
      ),
      child: child,
    );
  }
}

class _EditSection extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _EditSection({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: KindredTheme.radiusMedium,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: KindredTheme.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: KindredTheme.primary, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: KindredTheme.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: KindredTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: KindredTheme.textHint),
          ],
        ),
      ),
    );
  }
}

// ─── Bottom Sheets ────────────────────────────────────────────────────────────

class _TagEditorSheet extends StatefulWidget {
  final String title;
  final Map<String, List<String>> groups;
  final List<String> initial;
  final ValueChanged<List<String>> onSave;

  const _TagEditorSheet({
    required this.title,
    required this.groups,
    required this.initial,
    required this.onSave,
  });

  @override
  State<_TagEditorSheet> createState() => _TagEditorSheetState();
}

class _TagEditorSheetState extends State<_TagEditorSheet> {
  late List<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = List.from(widget.initial);
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (ctx, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: KindredTheme.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: KindredTheme.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  children: [
                    Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: () => widget.onSave(_selected),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(70, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      child: const Text('Save'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: TagSelector(
                    groups: widget.groups,
                    selected: _selected,
                    onChanged: (t) => setState(() => _selected = t),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LookingForEditorSheet extends StatefulWidget {
  final List<String> initial;
  final ValueChanged<List<String>> onSave;

  const _LookingForEditorSheet({
    required this.initial,
    required this.onSave,
  });

  @override
  State<_LookingForEditorSheet> createState() => _LookingForEditorSheetState();
}

class _LookingForEditorSheetState extends State<_LookingForEditorSheet> {
  late List<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = List.from(widget.initial);
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      minChildSize: 0.4,
      builder: (ctx, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: KindredTheme.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: KindredTheme.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  children: [
                    const Text(
                      'Looking For',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: () => widget.onSave(_selected),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(70, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      child: const Text('Save'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: kLookingForTags.map((tag) {
                      final isSelected = _selected.contains(tag);
                      return TagChip(
                        label: tag,
                        selected: isSelected,
                        onTap: () {
                          setState(() {
                            if (isSelected) {
                              _selected.remove(tag);
                            } else {
                              _selected.add(tag);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Gender Editor Bottom Sheet ───────────────────────────────────────────────

class _GenderEditorSheet extends StatefulWidget {
  final String current;
  final ValueChanged<String> onSelect;

  const _GenderEditorSheet({required this.current, required this.onSelect});

  @override
  State<_GenderEditorSheet> createState() => _GenderEditorSheetState();
}

class _GenderEditorSheetState extends State<_GenderEditorSheet> {
  late String _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.current;
  }

  @override
  Widget build(BuildContext context) {
    const genders = ['Male', 'Female', 'Prefer not to say'];

    return Container(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).padding.bottom + 24),
      decoration: const BoxDecoration(
        color: KindredTheme.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: KindredTheme.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Center(
            child: Text(
              'Change Gender',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 20),
          ...genders.map((g) {
            final isSelected = _selected == g;
            return GestureDetector(
              onTap: () {
                setState(() => _selected = g);
                widget.onSelect(g);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: isSelected ? KindredTheme.primaryLight : KindredTheme.surface,
                  borderRadius: KindredTheme.radiusMedium,
                  border: Border.all(
                    color: isSelected ? KindredTheme.primary : KindredTheme.divider,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isSelected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: isSelected ? KindredTheme.primary : KindredTheme.textHint,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      g,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: isSelected ? KindredTheme.primary : KindredTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

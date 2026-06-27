import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../providers/app_providers.dart';
import '../../widgets/tag_chip.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // State for about-you screen
  String _gender = 'Prefer not to say';
  bool _is18Plus = false;

  // Tag state
  List<String> _aboutTags = [];
  List<String> _interestTags = [];
  List<String> _lookingForTags = [];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage == 4) {
      // Screen 5 (index 4) — validate 18+
      if (!_is18Plus) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You must be 18 or older to use Kindred.'),
            backgroundColor: KindredTheme.error,
          ),
        );
        return;
      }
    }

    if (_currentPage < 7) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    final profile = UserProfile(
      gender: _gender,
      showGender: false,
      aboutTags: _aboutTags,
      interestTags: _interestTags,
      lookingForTags: _lookingForTags,
    );

    await ref.read(userProfileProvider.notifier).update(profile);
    await ref.read(userProfileProvider.notifier).setOnboardingDone();

    if (mounted) {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KindredTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            // Progress indicator
            _buildProgressBar(),

            // Page content
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) => setState(() => _currentPage = i),
                children: [
                  _WelcomePage(),
                  _InfoPage(
                    emoji: '⭐',
                    title: 'Your reputation\nmatters',
                    body:
                        'People can see how others have experienced conversations with you.\n\nBe respectful and help create a positive community.',
                  ),
                  _InfoPage(
                    emoji: '🔒',
                    title: 'Private\nby design',
                    body:
                        'Conversations are temporary and will be deleted after the session ends.\n\nYou can leave any conversation at any time.',
                  ),
                  _RulesPage(),
                  _AboutYouPage(
                    gender: _gender,
                    is18Plus: _is18Plus,
                    onGenderChanged: (g) => setState(() => _gender = g),
                    onIs18PlusChanged: (v) => setState(() => _is18Plus = v),
                  ),
                  _TagPage(
                    title: 'Which of these best\ndescribes you?',
                    subtitle: 'Optional · Select all that apply',
                    groups: kAboutTagGroups,
                    selected: _aboutTags,
                    onChanged: (t) => setState(() => _aboutTags = t),
                  ),
                  _TagPage(
                    title: "What are you\ninterested in?",
                    subtitle: 'Optional · Select all that apply',
                    groups: kInterestTagGroups,
                    selected: _interestTags,
                    onChanged: (t) => setState(() => _interestTags = t),
                  ),
                  _LookingForPage(
                    selected: _lookingForTags,
                    onChanged: (t) => setState(() => _lookingForTags = t),
                  ),
                ],
              ),
            ),

            // Navigation buttons
            _buildButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: List.generate(8, (i) {
          return Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 3,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: i <= _currentPage
                    ? KindredTheme.primary
                    : KindredTheme.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildButtons() {
    final isSkippable = _currentPage == 5 || _currentPage == 6 || _currentPage == 7;
    final isLast = _currentPage == 7;
    // Back button visible on pages 1-3 (welcome=0 has no back)
    final showBack = _currentPage >= 1 && _currentPage <= 3;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        children: [
          if (showBack) ...[
            OutlinedButton(
              onPressed: () {
                _pageController.previousPage(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeInOut,
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: KindredTheme.textSecondary,
                side: const BorderSide(color: KindredTheme.divider),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.arrow_back_rounded, size: 18),
                  SizedBox(width: 6),
                  Text('Back'),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          ElevatedButton(
            onPressed: _next,
            child: Text(isLast ? 'Get Started' : 'Continue'),
          ),
          if (isSkippable) ...[
            const SizedBox(height: 10),
            TextButton(
              onPressed: () {
                if (_currentPage < 7) {
                  _pageController.nextPage(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeInOut,
                  );
                } else {
                  _finish();
                }
              },
              child: const Text(
                'Skip',
                style: TextStyle(color: KindredTheme.textSecondary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Page Widgets ─────────────────────────────────────────────────────────────

class _WelcomePage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Logo
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [KindredTheme.primary, Color(0xFF6C3FD8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: KindredTheme.radiusMedium,
              boxShadow: KindredTheme.buttonShadow,
            ),
            child: const Icon(Icons.people_alt_rounded, color: Colors.white, size: 36),
          )
              .animate()
              .fadeIn(duration: 600.ms)
              .slideY(begin: 0.3, end: 0),
          const SizedBox(height: 32),
          Text(
            'Welcome to\nKindred',
            style: Theme.of(context).textTheme.displayLarge,
          )
              .animate(delay: 200.ms)
              .fadeIn(duration: 500.ms)
              .slideY(begin: 0.2, end: 0),
          const SizedBox(height: 8),
          Text(
            kAppSlogan,
            style: const TextStyle(
              fontSize: 16,
              color: KindredTheme.primary,
              fontWeight: FontWeight.w600,
            ),
          )
              .animate(delay: 300.ms)
              .fadeIn(duration: 500.ms),
          const SizedBox(height: 24),
          Text(
            'Talk to strangers anonymously.\n\nWhether you\'re looking for advice, a deep conversation, a study buddy, or simply someone to chat with, we\'ll help you find your people.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: KindredTheme.textSecondary,
                  height: 1.7,
                ),
          )
              .animate(delay: 400.ms)
              .fadeIn(duration: 500.ms),
        ],
      ),
    );
  }
}

class _InfoPage extends StatelessWidget {
  final String emoji;
  final String title;
  final String body;

  const _InfoPage({
    required this.emoji,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 52))
              .animate()
              .fadeIn(duration: 400.ms)
              .scale(begin: const Offset(0.7, 0.7)),
          const SizedBox(height: 24),
          Text(
            title,
            style: Theme.of(context).textTheme.displayMedium,
          )
              .animate(delay: 150.ms)
              .fadeIn(duration: 500.ms)
              .slideY(begin: 0.2, end: 0),
          const SizedBox(height: 20),
          Text(
            body,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: KindredTheme.textSecondary,
                  height: 1.7,
                ),
          )
              .animate(delay: 250.ms)
              .fadeIn(duration: 500.ms),
        ],
      ),
    );
  }
}

class _RulesPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('⚖️', style: TextStyle(fontSize: 52))
              .animate()
              .fadeIn(duration: 400.ms)
              .scale(begin: const Offset(0.7, 0.7)),
          const SizedBox(height: 24),
          Text(
            'Community\nRules',
            style: Theme.of(context).textTheme.displayMedium,
          )
              .animate(delay: 150.ms)
              .fadeIn(duration: 500.ms),
          const SizedBox(height: 16),
          Text(
            'Users who repeatedly receive reports may be temporarily banned.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: KindredTheme.textSecondary,
                ),
          )
              .animate(delay: 250.ms)
              .fadeIn(duration: 500.ms),
          const SizedBox(height: 20),
          ...[
            '5 reports (any category) = 24 hour ban',
            '3 bans = permanent ban',
          ].map((rule) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.only(top: 8, right: 12),
                    decoration: const BoxDecoration(
                      color: KindredTheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      rule,
                      style: const TextStyle(
                        fontSize: 15,
                        color: KindredTheme.textPrimary,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ).animate(delay: 350.ms).fadeIn(duration: 400.ms);
          }),
        ],
      ),
    );
  }
}

class _AboutYouPage extends StatelessWidget {
  final String gender;
  final bool is18Plus;
  final ValueChanged<String> onGenderChanged;
  final ValueChanged<bool> onIs18PlusChanged;

  const _AboutYouPage({
    required this.gender,
    required this.is18Plus,
    required this.onGenderChanged,
    required this.onIs18PlusChanged,
  });

  @override
  Widget build(BuildContext context) {
    final genders = ['Male', 'Female', 'Prefer not to say'];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('About You', style: Theme.of(context).textTheme.displayMedium)
              .animate()
              .fadeIn(duration: 500.ms),
          const SizedBox(height: 8),
          const Text(
            'Gender',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: KindredTheme.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),
          ...genders.map((g) {
            final selected = gender == g;
            return GestureDetector(
              onTap: () => onGenderChanged(g),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: selected ? KindredTheme.primaryLight : KindredTheme.surface,
                  borderRadius: KindredTheme.radiusMedium,
                  border: Border.all(
                    color: selected ? KindredTheme.primary : KindredTheme.divider,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: selected ? KindredTheme.primary : KindredTheme.textHint,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      g,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: selected
                            ? KindredTheme.primary
                            : KindredTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () => onIs18PlusChanged(!is18Plus),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: is18Plus ? KindredTheme.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: is18Plus ? KindredTheme.primary : KindredTheme.textHint,
                      width: 2,
                    ),
                  ),
                  child: is18Plus
                      ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
                      : null,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'I am 18 years of age or older',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: KindredTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TagPage extends StatelessWidget {
  final String title;
  final String subtitle;
  final Map<String, List<String>> groups;
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;

  const _TagPage({
    required this.title,
    required this.subtitle,
    required this.groups,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(28, 32, 28, 8),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.displayMedium)
                    .animate()
                    .fadeIn(duration: 500.ms),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(color: KindredTheme.textSecondary, fontSize: 14),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 120),
          sliver: SliverToBoxAdapter(
            child: TagSelector(
              groups: groups,
              selected: selected,
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

class _LookingForPage extends StatelessWidget {
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;

  const _LookingForPage({
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(28, 32, 28, 8),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'What are you\nlooking for?',
                  style: Theme.of(context).textTheme.displayMedium,
                ).animate().fadeIn(duration: 500.ms),
                const SizedBox(height: 6),
                const Text(
                  'Optional · Select all that apply',
                  style: TextStyle(color: KindredTheme.textSecondary, fontSize: 14),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 120),
          sliver: SliverToBoxAdapter(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kLookingForTags.map((tag) {
                final isSelected = selected.contains(tag);
                return TagChip(
                  label: tag,
                  selected: isSelected,
                  onTap: () {
                    final updated = List<String>.from(selected);
                    if (isSelected) {
                      updated.remove(tag);
                    } else {
                      updated.add(tag);
                    }
                    onChanged(updated);
                  },
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}

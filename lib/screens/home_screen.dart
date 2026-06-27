import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import '../core/theme.dart';
import '../core/constants.dart';
import '../providers/app_providers.dart';
import '../providers/socket_provider.dart';

import '../widgets/vibe_indicator.dart';
import '../widgets/tag_chip.dart';
import '../widgets/reputation_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  ReputationData _reputation = const ReputationData();
  bool _loadingReputation = false;

  // Fix 3: live online counter
  int _onlineCount = 0;
  StreamSubscription? _onlineCountSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
      _subscribeOnlineCount();
    });
  }

  @override
  void dispose() {
    _onlineCountSub?.cancel();
    super.dispose();
  }

  // ─── Fix 3: passive socket connection for online count ────────
  void _subscribeOnlineCount() {
    final socketService = ref.read(socketServiceProvider);
    _onlineCountSub = socketService.eventStream.listen((event) {
      if (!mounted) return;
      if (event['event'] == 'online_count') {
        final count = (event['data'] as Map<String, dynamic>)['count'];
        setState(() => _onlineCount = (count as int?) ?? 0);
      }
    });
    // Fetch initial count via HTTP (no socket connection needed on home)
    _fetchOnlineCount();
  }

  Future<void> _fetchOnlineCount() async {
    try {
      final response = await http.get(
        Uri.parse('$kServerUrl/api/user/online-count'),
      ).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) setState(() => _onlineCount = (data['count'] as int?) ?? 0);
      }
    } catch (_) {
      // Offline — keep showing 0
    }
  }

  // ─── Fix 2: load reputation + profile from Firestore ─────────
  Future<void> _loadData() async {
    setState(() => _loadingReputation = true);

    // Load profile from Firestore (Fix 2)
    await ref.read(userProfileProvider.notifier).loadFromFirestore();

    // Load reputation from server
    try {
      final deviceId = await ref.read(deviceIdProvider.future);
      final response = await http.get(
        Uri.parse('$kServerUrl/api/user/$deviceId/profile'),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            _reputation = ReputationData(
              ratingAvg: data['ratingAvg']?.toString(),
              ratingCount: data['ratingCount'] ?? 0,
              vibeScore: data['vibeScore'] ?? 'neutral',
              recentReports: (data['recentReports'] as List?)
                      ?.map((e) => Map<String, dynamic>.from(e as Map))
                      .toList() ??
                  [],
            );
          });
        }
      }
    } catch (_) {
      // Offline — show default reputation
    } finally {
      if (mounted) setState(() => _loadingReputation = false);
    }

    // Also refresh online count
    _fetchOnlineCount();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final vibe = VibeIndicator.fromString(_reputation.vibeScore);

    return Scaffold(
      backgroundColor: KindredTheme.surface,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [KindredTheme.primary, Color(0xFF6C3FD8)],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.people_alt_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 8),
            const Text('Kindred'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Reputation Card
              _SectionCard(
                title: 'Your Reputation',
                child: _loadingReputation
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : ReputationCard(
                        ratingAvg: _reputation.ratingAvg,
                        ratingCount: _reputation.ratingCount,
                        vibe: vibe,
                        recentReports: _reputation.recentReports,
                      ),
              )
                  .animate()
                  .fadeIn(duration: 400.ms)
                  .slideY(begin: 0.1, end: 0),

              const SizedBox(height: 12),

              // Gender Section
              _SectionCard(
                title: 'Gender',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.person_outline_rounded,
                          color: KindredTheme.textSecondary,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          profile.gender,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: KindredTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () {
                        ref.read(userProfileProvider.notifier).update(
                              profile.copyWith(showGender: !profile.showGender),
                            );
                      },
                      child: Row(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: profile.showGender
                                  ? KindredTheme.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: profile.showGender
                                    ? KindredTheme.primary
                                    : KindredTheme.textHint,
                                width: 2,
                              ),
                            ),
                            child: profile.showGender
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 14,
                                  )
                                : null,
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'Show gender to others',
                            style: TextStyle(
                              fontSize: 14,
                              color: KindredTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
                  .animate(delay: 100.ms)
                  .fadeIn(duration: 400.ms)
                  .slideY(begin: 0.1, end: 0),

              const SizedBox(height: 12),

              // About You Tags
              if (profile.aboutTags.isNotEmpty)
                _SectionCard(
                  title: 'About You',
                  action: TextButton(
                    onPressed: () => context.push('/settings'),
                    child: const Text('Edit'),
                  ),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children:
                        profile.aboutTags.map((t) => TagChip(label: t, small: true)).toList(),
                  ),
                )
                    .animate(delay: 200.ms)
                    .fadeIn(duration: 400.ms)
                    .slideY(begin: 0.1, end: 0),

              if (profile.aboutTags.isNotEmpty) const SizedBox(height: 12),

              // Interest Tags
              if (profile.interestTags.isNotEmpty)
                _SectionCard(
                  title: 'Interest Tags',
                  action: TextButton(
                    onPressed: () => context.push('/settings'),
                    child: const Text('Edit'),
                  ),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children:
                        profile.interestTags.map((t) => TagChip(label: t, small: true)).toList(),
                  ),
                )
                    .animate(delay: 300.ms)
                    .fadeIn(duration: 400.ms)
                    .slideY(begin: 0.1, end: 0),

              if (profile.interestTags.isNotEmpty) const SizedBox(height: 12),

              // Looking For Tags
              if (profile.lookingForTags.isNotEmpty)
                _SectionCard(
                  title: 'Looking For',
                  action: TextButton(
                    onPressed: () => context.push('/settings'),
                    child: const Text('Edit'),
                  ),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: profile.lookingForTags
                        .map((t) => TagChip(label: t, small: true, selected: true))
                        .toList(),
                  ),
                )
                    .animate(delay: 400.ms)
                    .fadeIn(duration: 400.ms)
                    .slideY(begin: 0.1, end: 0),

              const SizedBox(height: 28),

              // Bug 3 fix: Always show online counter (never hide it)
              Center(
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: KindredTheme.primaryLight,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: KindredTheme.primary.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Color(0xFF22C55E),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '$_onlineCount ${_onlineCount == 1 ? 'person' : 'people'} online right now',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: KindredTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ).animate(delay: 450.ms).fadeIn(duration: 400.ms),

              // CTA Button
              Container(
                decoration: BoxDecoration(
                  boxShadow: KindredTheme.buttonShadow,
                ),
                child: ElevatedButton(
                  onPressed: () => context.push('/searching'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.people_alt_rounded, size: 20),
                      SizedBox(width: 8),
                      Text("Let's Find Your People"),
                    ],
                  ),
                ),
              )
                  .animate(delay: 500.ms)
                  .fadeIn(duration: 400.ms)
                  .slideY(begin: 0.2, end: 0),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? action;

  const _SectionCard({
    required this.title,
    required this.child,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: KindredTheme.background,
        borderRadius: KindredTheme.radiusMedium,
        boxShadow: KindredTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: KindredTheme.textSecondary,
                  letterSpacing: 0.8,
                ),
              ),
              const Spacer(),
              if (action != null) action!,
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

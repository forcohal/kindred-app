import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../core/theme.dart';
import '../widgets/tag_chip.dart';

class MatchFoundScreen extends StatelessWidget {
  final String sessionId;
  final Map<String, dynamic> partnerProfile;

  const MatchFoundScreen({
    super.key,
    required this.sessionId,
    required this.partnerProfile,
  });

  @override
  Widget build(BuildContext context) {
    final lookingForTags =
        List<String>.from(partnerProfile['lookingForTags'] ?? []);

    return Scaffold(
      backgroundColor: KindredTheme.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Checkmark animation
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: KindredTheme.primary,
                    shape: BoxShape.circle,
                    boxShadow: KindredTheme.buttonShadow,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 52,
                  ),
                )
                    .animate()
                    .scale(
                      begin: const Offset(0, 0),
                      end: const Offset(1, 1),
                      duration: 500.ms,
                      curve: Curves.elasticOut,
                    )
                    .fadeIn(duration: 300.ms),

                const SizedBox(height: 28),

                // Fix 4: bot-specific vs normal title
                Text(
                  partnerProfile['isBot'] == true
                      ? 'Test Bot Match 🤖'
                      : 'Match Found! 🎉',
                  style: Theme.of(context).textTheme.headlineLarge,
                  textAlign: TextAlign.center,
                )
                    .animate(delay: 400.ms)
                    .fadeIn(duration: 400.ms)
                    .slideY(begin: 0.2, end: 0),

                const SizedBox(height: 16),

                if (partnerProfile['isBot'] == true) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3CD),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      '⚠️ This is a developer test bot — not a real user.\nAll chat features work normally.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF856404),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ).animate(delay: 450.ms).fadeIn(duration: 400.ms),
                ] else if (lookingForTags.isNotEmpty) ...[
                  const Text(
                    'Matched with someone looking for:',
                    style: TextStyle(
                      fontSize: 14,
                      color: KindredTheme.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  )
                      .animate(delay: 500.ms)
                      .fadeIn(duration: 400.ms),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: lookingForTags
                        .map((t) => TagChip(label: t, selected: true))
                        .toList(),
                  )
                      .animate(delay: 600.ms)
                      .fadeIn(duration: 400.ms),
                  const SizedBox(height: 24),
                ],

                Text(
                  'Say hello 👋',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: KindredTheme.textSecondary,
                      ),
                )
                    .animate(delay: 700.ms)
                    .fadeIn(duration: 400.ms),

                const SizedBox(height: 48),

                ElevatedButton(
                  onPressed: () {
                    context.pushReplacement('/chat', extra: {
                      'sessionId': sessionId,
                      'partnerProfile': partnerProfile,
                    });
                  },
                  child: const Text('Start Chatting →'),
                )
                    .animate(delay: 800.ms)
                    .fadeIn(duration: 400.ms)
                    .slideY(begin: 0.3, end: 0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

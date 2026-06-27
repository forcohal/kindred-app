import 'package:flutter/material.dart';
import '../core/theme.dart';
import 'vibe_indicator.dart';
import 'tag_chip.dart';

class ReputationCard extends StatelessWidget {
  final String? ratingAvg;
  final int ratingCount;
  final VibeLevel vibe;
  final List<Map<String, dynamic>> recentReports;
  final bool compact;

  const ReputationCard({
    super.key,
    this.ratingAvg,
    this.ratingCount = 0,
    this.vibe = VibeLevel.neutral,
    this.recentReports = const [],
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 14 : 18),
      decoration: BoxDecoration(
        color: KindredTheme.surface,
        borderRadius: KindredTheme.radiusMedium,
        boxShadow: KindredTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              VibeIndicator(vibe: vibe, size: 14),
              const Spacer(),
              if (ratingCount >= 1) ...[
                const Icon(Icons.star_rounded, color: Color(0xFFF39C12), size: 18),
                const SizedBox(width: 4),
                Text(
                  ratingAvg ?? '-',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: KindredTheme.textPrimary,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '($ratingCount)',
                  style: const TextStyle(
                    fontSize: 13,
                    color: KindredTheme.textSecondary,
                  ),
                ),
              ] else
                const Text(
                  'New User',
                  style: TextStyle(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    color: KindredTheme.textSecondary,
                  ),
                ),
            ],
          ),
          if (recentReports.isNotEmpty && !compact) ...[
            const SizedBox(height: 12),
            const Text(
              'Recently reported for:',
              style: TextStyle(
                fontSize: 12,
                color: KindredTheme.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: recentReports.map((r) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: KindredTheme.vibeRed.withValues(alpha: 0.1),
                    borderRadius: KindredTheme.radiusFull,
                  ),
                  child: Text(
                    '${r['category']} (${r['count']})',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: KindredTheme.vibeRed,
                    ),
                  ),
                );
              }).toList(),
            ),
          ] else if (!compact) ...[
            const SizedBox(height: 10),
            const Text(
              'Recent Reports: None',
              style: TextStyle(
                fontSize: 12,
                color: KindredTheme.textHint,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class PartnerInfoCard extends StatelessWidget {
  final Map<String, dynamic> partnerProfile;

  const PartnerInfoCard({super.key, required this.partnerProfile});

  @override
  Widget build(BuildContext context) {
    final vibe = VibeIndicator.fromString(partnerProfile['vibe'] as String?);
    final ratingAvg = partnerProfile['ratingAvg'];
    final ratingCount = (partnerProfile['ratingCount'] as int?) ?? 0;
    final recentReports = (partnerProfile['recentReports'] as List?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList() ??
        [];
    final aboutTags = List<String>.from(partnerProfile['aboutTags'] ?? []);
    final lookingForTags = List<String>.from(partnerProfile['lookingForTags'] ?? []);
    final gender = partnerProfile['gender'] as String?;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: KindredTheme.surface,
        borderRadius: KindredTheme.radiusMedium,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Vibe + Rating
          Row(
            children: [
              VibeIndicator(vibe: vibe, size: 10),
              const SizedBox(width: 8),
              const Text(
                'Stranger',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: KindredTheme.textPrimary,
                ),
              ),
              const Spacer(),
              if (ratingCount >= 1) ...[
                const Icon(Icons.star_rounded, color: Color(0xFFF39C12), size: 14),
                const SizedBox(width: 2),
                Text(
                  '${ratingAvg ?? '-'} ($ratingCount)',
                  style: const TextStyle(fontSize: 12, color: KindredTheme.textSecondary),
                ),
              ] else
                const Text(
                  'New User',
                  style: TextStyle(fontSize: 12, color: KindredTheme.textHint),
                ),
            ],
          ),
          // Gender
          if (gender != null) ...[
            const SizedBox(height: 6),
            Text(
              'Gender: $gender',
              style: const TextStyle(fontSize: 12, color: KindredTheme.textSecondary),
            ),
          ],
          // Reports
          if (recentReports.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'Recently reported for:',
              style: TextStyle(fontSize: 11, color: KindredTheme.textSecondary),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: recentReports.map((r) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: KindredTheme.vibeRed.withValues(alpha: 0.1),
                    borderRadius: KindredTheme.radiusFull,
                  ),
                  child: Text(
                    '${r['category']} (${r['count']})',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: KindredTheme.vibeRed,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          // Tags
          if (lookingForTags.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'Looking For:',
              style: TextStyle(fontSize: 11, color: KindredTheme.textSecondary),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: lookingForTags.map((t) => TagChip(label: t, small: true)).toList(),
            ),
          ],
          if (aboutTags.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'About:',
              style: TextStyle(fontSize: 11, color: KindredTheme.textSecondary),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: aboutTags.map((t) => TagChip(label: t, small: true)).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

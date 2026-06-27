import 'package:flutter/material.dart';
import '../core/theme.dart';

enum VibeLevel { trusted, neutral, flagged }

class VibeIndicator extends StatelessWidget {
  final VibeLevel vibe;
  final double size;
  final bool showLabel;

  const VibeIndicator({
    super.key,
    required this.vibe,
    this.size = 12,
    this.showLabel = true,
  });

  static VibeLevel fromString(String? s) {
    switch (s) {
      case 'trusted':
        return VibeLevel.trusted;
      case 'flagged':
        return VibeLevel.flagged;
      default:
        return VibeLevel.neutral;
    }
  }

  Color get _color {
    switch (vibe) {
      case VibeLevel.trusted:
        return KindredTheme.vibeGreen;
      case VibeLevel.flagged:
        return KindredTheme.vibeRed;
      case VibeLevel.neutral:
        return KindredTheme.vibeYellow;
    }
  }

  String get _label {
    switch (vibe) {
      case VibeLevel.trusted:
        return 'Trusted';
      case VibeLevel.flagged:
        return 'Flagged';
      case VibeLevel.neutral:
        return 'Neutral';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: _color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: _color.withValues(alpha: 0.4),
                blurRadius: 6,
                spreadRadius: 1,
              ),
            ],
          ),
        ),
        if (showLabel) ...[
          const SizedBox(width: 6),
          Text(
            _label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _color,
            ),
          ),
        ],
      ],
    );
  }
}

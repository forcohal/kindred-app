import 'package:flutter/material.dart';
import '../core/theme.dart';

class TagChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool small;

  const TagChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          horizontal: small ? 10 : 14,
          vertical: small ? 5 : 8,
        ),
        decoration: BoxDecoration(
          color: selected ? KindredTheme.primary : KindredTheme.surface,
          borderRadius: KindredTheme.radiusFull,
          border: Border.all(
            color: selected ? KindredTheme.primary : KindredTheme.divider,
            width: 1.5,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: KindredTheme.primary.withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: small ? 12 : 13,
            fontWeight: FontWeight.w500,
            color: selected ? Colors.white : KindredTheme.textPrimary,
          ),
        ),
      ),
    );
  }
}

class TagSelector extends StatelessWidget {
  final Map<String, List<String>> groups;
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;

  const TagSelector({
    super.key,
    required this.groups,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: groups.entries.map((entry) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 10, top: 4),
              child: Text(
                entry.key,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: KindredTheme.textSecondary,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: entry.value.map((tag) {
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
            const SizedBox(height: 20),
          ],
        );
      }).toList(),
    );
  }
}

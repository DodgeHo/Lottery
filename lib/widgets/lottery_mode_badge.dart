import 'package:flutter/material.dart';

class LotteryModeBadge extends StatelessWidget {
  const LotteryModeBadge({super.key, required this.isCompound});

  final bool isCompound;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: isCompound
            ? colorScheme.tertiaryContainer
            : colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        isCompound ? '复式' : '单式',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: isCompound
              ? colorScheme.onTertiaryContainer
              : colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

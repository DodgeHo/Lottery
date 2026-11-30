import 'package:flutter/material.dart';

class NumberPickerBoard extends StatelessWidget {
  const NumberPickerBoard({
    super.key,
    required this.title,
    required this.rangeEnd,
    required this.selectedNumbers,
    required this.minimumSelection,
    required this.color,
    required this.onNumberTap,
    required this.helperText,
  });

  final String title;
  final int rangeEnd;
  final List<int> selectedNumbers;
  final int minimumSelection;
  final Color color;
  final ValueChanged<int> onNumberTap;
  final String helperText;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(width: 8),
            Text(
              '已选 ${selectedNumbers.length} · 至少 $minimumSelection 个',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: selectedNumbers.length >= minimumSelection
                        ? Theme.of(context).colorScheme.primary
                        : null,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(helperText, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List<Widget>.generate(rangeEnd, (index) {
            final number = index + 1;
            final selected = selectedNumbers.contains(number);
            return _PickBall(
              key: ValueKey<String>('number-$title-$number'),
              number: number,
              color: color,
              selected: selected,
              onTap: () => onNumberTap(number),
            );
          }),
        ),
      ],
    );
  }
}

class _PickBall extends StatelessWidget {
  const _PickBall({
    super.key,
    required this.number,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final int number;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? color : Colors.white,
          border: Border.all(color: color, width: 1.4),
          boxShadow: selected
              ? const [BoxShadow(color: Colors.black26, blurRadius: 5, offset: Offset(0, 2))]
              : null,
        ),
        child: Text(
          number.toString().padLeft(2, '0'),
          style: TextStyle(
            color: selected ? Colors.white : color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

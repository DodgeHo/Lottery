import 'package:flutter/material.dart';

import '../models/lottery_type.dart';

class ColorBallRow extends StatelessWidget {
  const ColorBallRow({
    super.key,
    required this.type,
    required this.mainNumbers,
    required this.specialNumbers,
  });

  final LotteryType type;
  final List<int> mainNumbers;
  final List<int> specialNumbers;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ...mainNumbers.map((n) => _Ball(number: n, color: _mainColor(type))),
        const Text('+', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ...specialNumbers.map((n) => _Ball(number: n, color: _specialColor(type))),
      ],
    );
  }

  Color _mainColor(LotteryType type) {
    switch (type) {
      case LotteryType.doubleColorBall:
        return const Color(0xFFDB2B39);
      case LotteryType.superLotto:
        return const Color(0xFFF18701);
    }
  }

  Color _specialColor(LotteryType type) {
    switch (type) {
      case LotteryType.doubleColorBall:
        return const Color(0xFF1E5AA8);
      case LotteryType.superLotto:
        return const Color(0xFF0A9396);
    }
  }
}

class _Ball extends StatelessWidget {
  const _Ball({required this.number, required this.color});

  final int number;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 3, offset: Offset(0, 1)),
        ],
      ),
      child: Text(
        number.toString().padLeft(2, '0'),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

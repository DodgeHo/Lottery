class PrizeEvaluation {
  const PrizeEvaluation({
    required this.mainHit,
    required this.specialHit,
    required this.prizeLevel,
    required this.isWinning,
  });

  final int mainHit;
  final int specialHit;
  final String prizeLevel;
  final bool isWinning;
}

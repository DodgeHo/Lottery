import '../models/draw_result.dart';
import '../models/lottery_ticket.dart';
import '../models/lottery_type.dart';
import '../models/prize_evaluation.dart';

class PrizeChecker {
  PrizeEvaluation evaluate({required LotteryTicket ticket, required DrawResult draw}) {
    final mainHit = ticket.mainNumbers.where(draw.mainNumbers.contains).length;
    final specialHit = ticket.specialNumbers.where(draw.specialNumbers.contains).length;

    switch (ticket.type) {
      case LotteryType.doubleColorBall:
        return PrizeEvaluation(
          mainHit: mainHit,
          specialHit: specialHit,
          prizeLevel: _ssqLevel(mainHit, specialHit),
          isWinning: _ssqLevel(mainHit, specialHit) != '未中奖',
        );
      case LotteryType.superLotto:
        return PrizeEvaluation(
          mainHit: mainHit,
          specialHit: specialHit,
          prizeLevel: _dltLevel(mainHit, specialHit),
          isWinning: _dltLevel(mainHit, specialHit) != '未中奖',
        );
    }
  }

  String _ssqLevel(int redHit, int blueHit) {
    if (redHit == 6 && blueHit == 1) return '一等奖';
    if (redHit == 6 && blueHit == 0) return '二等奖';
    if (redHit == 5 && blueHit == 1) return '三等奖';
    if ((redHit == 5 && blueHit == 0) || (redHit == 4 && blueHit == 1)) return '四等奖';
    if ((redHit == 4 && blueHit == 0) || (redHit == 3 && blueHit == 1)) return '五等奖';
    if ((redHit == 2 && blueHit == 1) || (redHit == 1 && blueHit == 1) || (redHit == 0 && blueHit == 1)) {
      return '六等奖';
    }
    return '未中奖';
  }

  String _dltLevel(int frontHit, int backHit) {
    if (frontHit == 5 && backHit == 2) return '一等奖';
    if (frontHit == 5 && backHit == 1) return '二等奖';
    if (frontHit == 5 && backHit == 0) return '三等奖';
    if (frontHit == 4 && backHit == 2) return '四等奖';
    if (frontHit == 4 && backHit == 1) return '五等奖';
    if (frontHit == 3 && backHit == 2) return '六等奖';
    if (frontHit == 4 && backHit == 0) return '七等奖';
    if ((frontHit == 3 && backHit == 1) || (frontHit == 2 && backHit == 2)) return '八等奖';
    if ((frontHit == 3 && backHit == 0) ||
        (frontHit == 2 && backHit == 1) ||
        (frontHit == 1 && backHit == 2) ||
        (frontHit == 0 && backHit == 2)) {
      return '九等奖';
    }
    return '未中奖';
  }
}

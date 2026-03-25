enum LotteryType { doubleColorBall, superLotto }

extension LotteryTypeX on LotteryType {
  static LotteryType fromShortCode(String code) {
    switch (code) {
      case 'ssq':
        return LotteryType.doubleColorBall;
      case 'dlt':
        return LotteryType.superLotto;
      default:
        return LotteryType.doubleColorBall;
    }
  }

  String get displayName {
    switch (this) {
      case LotteryType.doubleColorBall:
        return '双色球';
      case LotteryType.superLotto:
        return '大乐透';
    }
  }

  String get shortCode {
    switch (this) {
      case LotteryType.doubleColorBall:
        return 'ssq';
      case LotteryType.superLotto:
        return 'dlt';
    }
  }

  int get mainCount {
    switch (this) {
      case LotteryType.doubleColorBall:
        return 6;
      case LotteryType.superLotto:
        return 5;
    }
  }

  int get specialCount {
    switch (this) {
      case LotteryType.doubleColorBall:
        return 1;
      case LotteryType.superLotto:
        return 2;
    }
  }

  int get mainMin => 1;

  int get mainMax {
    switch (this) {
      case LotteryType.doubleColorBall:
        return 33;
      case LotteryType.superLotto:
        return 35;
    }
  }

  int get specialMin => 1;

  int get specialMax {
    switch (this) {
      case LotteryType.doubleColorBall:
        return 16;
      case LotteryType.superLotto:
        return 12;
    }
  }

  String get inputHint {
    switch (this) {
      case LotteryType.doubleColorBall:
        return '示例: 01 03 08 15 22 30 + 12';
      case LotteryType.superLotto:
        return '示例: 02 11 19 27 34 + 03 10';
    }
  }

  int get maxGroups => 5;
}

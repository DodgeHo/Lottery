import 'package:flutter_test/flutter_test.dart';
import 'package:lottery/models/lottery_ticket.dart';
import 'package:lottery/models/lottery_type.dart';

void main() {
  test('号码超过单式数量时识别为复式', () {
    final single = LotteryTicket(
      type: LotteryType.doubleColorBall,
      mainNumbers: const [1, 2, 3, 4, 5, 6],
      specialNumbers: const [1],
    );
    final compoundMain = LotteryTicket(
      type: LotteryType.doubleColorBall,
      mainNumbers: const [1, 2, 3, 4, 5, 6, 7],
      specialNumbers: const [1],
    );
    final compoundSpecial = LotteryTicket(
      type: LotteryType.doubleColorBall,
      mainNumbers: const [1, 2, 3, 4, 5, 6],
      specialNumbers: const [1, 2],
    );

    expect(single.isCompound, isFalse);
    expect(compoundMain.isCompound, isTrue);
    expect(compoundSpecial.isCompound, isTrue);
  });
}

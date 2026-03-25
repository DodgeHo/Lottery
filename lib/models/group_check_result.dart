import 'lottery_ticket.dart';
import 'prize_evaluation.dart';

class GroupCheckResult {
  const GroupCheckResult({required this.group, required this.evaluation});

  final LotteryTicket group;
  final PrizeEvaluation evaluation;
}

import 'package:sembast_web/sembast_web.dart';

Future<Database> openLotteryDatabase() {
  return databaseFactoryWeb.openDatabase('lottery.db');
}

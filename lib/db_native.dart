import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';
import 'package:sembast/sembast_memory.dart';

Future<Database> openLotteryDatabase() async {
  if (Platform.environment['FLUTTER_TEST'] == 'true') {
    return databaseFactoryMemory.openDatabase('lottery_test.db');
  }

  final supportDir = await getApplicationSupportDirectory();
  await supportDir.create(recursive: true);
  final dbPath = p.join(supportDir.path, 'lottery.db');
  return databaseFactoryIo.openDatabase(dbPath);
}

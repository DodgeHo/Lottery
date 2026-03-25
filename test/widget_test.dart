// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:lottery/main.dart';

void main() {
  testWidgets('Lottery app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const LotteryApp());
    await tester.pumpAndSettle();

    expect(find.text('彩球通'), findsWidgets);
    expect(find.text('红球区'), findsOneWidget);
    expect(find.text('加入当前组'), findsOneWidget);
  });
}

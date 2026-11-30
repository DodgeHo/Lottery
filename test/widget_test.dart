// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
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

  testWidgets('双色球支持复式选号并显示标签', (WidgetTester tester) async {
    await tester.pumpWidget(const LotteryApp());
    await tester.pumpAndSettle();

    for (var number = 1; number <= 7; number++) {
      final ball = find.byKey(ValueKey<String>('number-红球区-$number'));
      await tester.ensureVisible(ball);
      await tester.tap(ball);
      await tester.pump();
    }

    for (var number = 1; number <= 2; number++) {
      final ball = find.byKey(ValueKey<String>('number-蓝球区-$number'));
      await tester.ensureVisible(ball);
      await tester.tap(ball);
      await tester.pump();
    }

    expect(find.text('复式'), findsOneWidget);
    expect(find.text('已选 7 · 至少 6 个'), findsOneWidget);
    expect(find.text('已选 2 · 至少 1 个'), findsOneWidget);

    final addButton = find.text('加入当前组');
    await tester.ensureVisible(addButton);
    await tester.tap(addButton);
    await tester.pump();

    expect(find.text('复式'), findsOneWidget);
    expect(find.textContaining('01 02 03 04 05 06 07 + 01 02'), findsOneWidget);
  });
}

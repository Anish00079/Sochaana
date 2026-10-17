import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/quiz_rules.dart';
import 'package:nepal_quiz/adventure.dart';
import 'package:nepal_quiz/source_links.dart';

void main() {
  test('60 percent threshold handles full, short, and empty rounds', () {
    expect(const RoundResult(6, 10).passed, isTrue);
    expect(const RoundResult(5, 10).passed, isFalse);
    expect(const RoundResult(4, 7).passed, isFalse);
    expect(const RoundResult(5, 7).passed, isTrue);
    expect(const RoundResult(3, 5).passed, isTrue);
    expect(const RoundResult(0, 0).passed, isFalse);
    expect(const RoundResult(0, 7).needed, 5);
  });
  testWidgets('score card announces pass at 60 and encourages retry below it', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: RoundScoreCard(result: RoundResult(6, 10))),
      ),
    );
    expect(find.text('60%'), findsOneWidget);
    expect(find.text('PASSED — great exploring!'), findsOneWidget);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: RoundScoreCard(result: RoundResult(5, 10))),
      ),
    );
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('Not passed yet — keep exploring!'), findsOneWidget);
  });
  testWidgets(
    'reading sources do not display imported question-book references',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ReadingSources(
              source: 'History of Nepal Question Bank, Q1, p. 2 | https://example.org/history',
            ),
          ),
        ),
      );
      expect(find.textContaining('Question Bank'), findsNothing);
      await tester.tap(find.text('Further reading'));
      await tester.pumpAndSettle();
      expect(find.text('https://example.org/history'), findsOneWidget);
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/timed_challenge.dart';
import 'package:nepal_quiz/timed_round.dart';

List<Map<String, dynamic>> pool() => List.generate(
  15,
  (i) => {
    'id': 'q$i',
    'prompt': 'Question $i?',
    'choices': ['Yes', 'No'],
    'correct': 0,
    'category': 'history',
    'explanation': 'Explanation $i',
  },
);

void main() {
  testWidgets(
    'setup offers all presets and opens a five-minute subject round',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: TimedSetupPage(
            questions: pool(),
            photos: const [],
            subjects: const [('history', 'History')],
            matchesCategory: (q, subject) =>
                subject == null || q['category'] == subject,
            bestFor: (_, _) => 0,
            onComplete: (_) async {},
          ),
        ),
      );
      for (final seconds in timedDurations) {
        expect(
          find.widgetWithText(ChoiceChip, timedDurationLabel(seconds)),
          findsOneWidget,
        );
      }
      await tester.ensureVisible(find.text('5 min'));
      await tester.tap(find.text('5 min'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('History').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Start 5 min challenge'), 250);
      await tester.tap(find.text('Start 5 min challenge'));
      await tester.pumpAndSettle();
      final page = tester.widget<TimedChallengePage>(
        find.byType(TimedChallengePage),
      );
      expect(page.round.seconds, 300);
      expect(page.round.subject, 'history');
      expect(find.text('5:00'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'answers advance instantly, end round saves once and review explains answers',
    (tester) async {
      final round = TimedRound(questions: pool(), seconds: 60, shuffle: false);
      var saves = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: TimedChallengePage(
            round: round,
            photos: const [],
            onComplete: (_) async {
              saves++;
            },
          ),
        ),
      );
      final firstTap = tester
          .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'A  Yes'))
          .onPressed!;
      firstTap();
      firstTap();
      await tester.pump();
      await tester.pump();
      expect(round.answered, 1);
      expect(find.text('Question 1?'), findsOneWidget);
      await tester.tap(find.text('Skip question'));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('End round'));
      await tester.pumpAndSettle();
      expect(find.text('Timed results'), findsOneWidget);
      expect(round.result!.skipped, 1);
      expect(saves, 1);
      await tester.scrollUntilVisible(find.text('Review this round'), 250);
      await tester.tap(find.text('Review this round'));
      await tester.pumpAndSettle();
      expect(find.text('Your timed discoveries'), findsOneWidget);
      expect(find.text('Explanation 0'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'timeout automatically ends empty round and resume cannot pause the clock',
    (tester) async {
      var now = DateTime(2026, 9, 20);
      final round = TimedRound(questions: pool(), seconds: 30, now: () => now);
      var saves = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: TimedChallengePage(
            round: round,
            photos: const [],
            onComplete: (_) async {
              saves++;
            },
          ),
        ),
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(minutes: 2));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Time’s up!'), findsOneWidget);
      expect(round.result!.answered, 0);
      expect(saves, 1);
      await tester.pump(const Duration(seconds: 2));
      expect(saves, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('foreground timer ends at deadline without another tap', (
    tester,
  ) async {
    var now = DateTime(2026, 9, 20);
    final round = TimedRound(questions: pool(), seconds: 30, now: () => now);
    await tester.pumpWidget(
      MaterialApp(
        home: TimedChallengePage(
          round: round,
          photos: const [],
          onComplete: (_) async {},
        ),
      ),
    );
    now = now.add(const Duration(seconds: 30));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text('Time’s up!'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

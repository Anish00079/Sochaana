import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/main.dart';
import 'package:nepal_quiz/language.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Home starts a real quiz above the fold and tracks its first answer',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'welcomeGuestV1': true});
      final state = (await tester.runAsync(() async {
        final s = QuizState();
        await s.initialize();
        return s;
      }))!;
      await tester.pumpWidget(NepalQuizApp(state: state));
      await tester.pumpAndSettle();
      expect(find.text('Play now').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Play now'));
      await tester.pumpAndSettle();
      final quiz = tester.widget<QuizPage>(find.byType(QuizPage));
      final questions = quiz.quiz['questions'] as List;
      expect(questions.length, 10);
      final q = questions.first;
      // Nepal date labels may add BS formatting; locate the original answer
      // widget instead of assuming its displayed text is the raw bank string.
      final choice = find.byWidgetPredicate(
        (w) => w is AppText && w.data == q['choices'][q['correct']],
      );
      // Long randomly selected prompts can leave the answer outside the lazy list.
      await tester.scrollUntilVisible(choice, 180);
      await tester.pumpAndSettle();
      await tester.tap(choice);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check answer'));
      await tester.pumpAndSettle();
      expect(find.text('+10 points'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('10 / 100 points'), -200);
      await tester.pumpAndSettle();
      expect(find.text('10 / 100 points'), findsOneWidget);
      expect(state.progress.answersToday(DateTime.now()), 1);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('1 / 10'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Home topic challenge starts only questions in that subject', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'welcomeGuestV1': true});
    final state = (await tester.runAsync(() async {
      final s = QuizState();
      await s.initialize();
      return s;
    }))!;
    await tester.pumpWidget(NepalQuizApp(state: state));
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(find.text('History')),
      alignment: 0.4,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Play Nepal History'), 200);
    await tester.tap(find.text('Play Nepal History'));
    await tester.pumpAndSettle();
    final questions =
        tester.widget<QuizPage>(find.byType(QuizPage)).quiz['questions']
            as List;
    expect(questions.length, 10);
    expect(questions.every((q) => state.matchesCategory(q, 'history')), isTrue);
    expect(tester.takeException(), isNull);
  });
}

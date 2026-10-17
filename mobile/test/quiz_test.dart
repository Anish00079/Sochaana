import 'package:nepal_quiz/online_availability.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/main.dart';
import 'package:nepal_quiz/language.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<QuizState> createState() async {
  SharedPreferences.setMockInitialValues({'welcomeGuestV1': true});
  final state = QuizState();
  await state.initialize();
  return state;
}

Future<void> reveal(
  WidgetTester tester,
  Finder finder, [
  double delta = 200,
]) async {
  await tester.scrollUntilVisible(
    finder,
    delta,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Britannica facts reveal only after grading and retain their own source',
    (tester) async {
      final state = (await tester.runAsync(createState))!;
      final quiz = state.practiceQuiz(
        state.samples.where((q) => q['id'] == 'np-discovery-early-01'),
      );
      final q = quiz['questions'][0];
      await tester.pumpWidget(
        MaterialApp(
          home: QuizPage(state: state, quiz: quiz),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Read Britannica'), findsNothing);
      expect(find.text(q['facts'][0]['text']), findsNothing);
      await reveal(tester, find.text(q['choices'][q['correct']]));
      await tester.tap(find.text(q['choices'][q['correct']]));
      await tester.pump();
      await reveal(tester, find.text('Check answer'));
      await tester.tap(find.text('Check answer'));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Read Britannica'));
      expect(find.text(q['facts'][0]['text']), findsOneWidget);
      expect(find.text('Read Wikipedia'), findsNothing);
      await reveal(tester, find.text('About this source'));
      await tester.tap(find.text('About this source'));
      await tester.pumpAndSettle();
      await reveal(tester, find.text(q['facts'][0]['sourceNote']));
      expect(find.text(q['facts'][0]['url']), findsOneWidget);
      expect(find.textContaining('CC BY-SA 4.0'), findsNothing);
      expect(find.textContaining('null'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ten-question round advances, saves each answer once and retries only mistakes',
    (tester) async {
      final state = (await tester.runAsync(createState))!;
      final quiz = await state.startQuiz('history-01');
      final questions = quiz['questions'] as List;
      await tester.pumpWidget(
        MaterialApp(
          home: QuizPage(state: state, quiz: quiz),
        ),
      );
      await tester.pumpAndSettle();
      for (var i = 0; i < 10; i++) {
        final q = questions[i];
        final selected = i == 0
            ? ((q['correct'] as int) + 1) % 4
            : q['correct'];
        final option = find.byWidgetPredicate(
          (w) => w is AppText && w.data == q['choices'][selected],
        );
        await reveal(tester, option);
        await tester.tap(option);
        await tester.pump();
        await tester.tap(find.text('Check answer'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(i == 9 ? 'See my result' : 'Next question'));
        await tester.pumpAndSettle();
      }
      expect(find.text('90 / 100 points'), findsOneWidget);
      expect(state.progress.mastered.length, 9);
      expect(state.progress.todayAnswers, 10);
      await reveal(tester, find.text('Practise 1 missed question'));
      await tester.tap(find.text('Practise 1 missed question'));
      await tester.pumpAndSettle();
      expect(find.text('QUESTION 1 OF 1'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is AppText && w.data == questions.first['prompt'],
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('study cards reveal answers and reset on the next card', (
    tester,
  ) async {
    final state = (await tester.runAsync(createState))!;
    await tester.pumpWidget(
      MaterialApp(
        home: LessonPage(
          state: state,
          category: 'dynasty-gopala',
          title: 'Gopala dynasty',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('STUDY CARD 1 / 7'), findsOneWidget);
    await reveal(tester, find.text('Reveal the answer'));
    await tester.tap(find.text('Reveal the answer'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Traditional account: The Gopala'),
      findsOneWidget,
    );
    await reveal(tester, find.text('Did you know?'));
    expect(find.text('Read Wikipedia'), findsOneWidget);
    await reveal(tester, find.text('Next card'));
    await tester.tap(find.text('Next card'));
    await tester.pumpAndSettle();
    expect(find.text('STUDY CARD 2 / 7'), findsOneWidget);
    expect(find.text('Did you know?'), findsNothing);
    expect(find.text('Reveal the answer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'phone navigation separates guided learning, practice and progress',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = (await tester.runAsync(createState))!;
      await tester.pumpWidget(NepalQuizApp(state: state));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Go to Home SochaaNaa!'), findsOneWidget);
      expect(find.text('Think you know Nepal?'), findsOneWidget);
      expect(find.text('Play now').hitTestable(), findsOneWidget);
      expect(find.text('Rankings'), findsNothing);
      expect(find.text('Coming soon'), findsNothing);
      await tester.tap(find.text('Practice').last);
      await tester.pumpAndSettle();
      expect(find.text('Start a 10-question quiz'), findsOneWidget);
      await tester.tap(find.text('Progress').last);
      await tester.pumpAndSettle();
      expect(find.text('Your progress'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'offline quiz grades a correct answer without awarding online XP',
    (tester) async {
      final state = (await tester.runAsync(createState))!;
      final quiz = state.practiceQuiz(
        state.samples.where((q) => q['id'] == 'geo-sagarmatha'),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: QuizPage(state: state, quiz: quiz),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Did you know?'), findsNothing);
      final submit = find.widgetWithText(FilledButton, 'Check answer');
      await reveal(tester, submit);
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      await reveal(tester, find.text('Mount Everest'));
      await tester.tap(find.text('Mount Everest'));
      await tester.pump();
      await reveal(tester, submit);
      await tester.tap(submit);
      // A second tap before the next frame must not award points twice.
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('You’ve got it!'), findsOneWidget);
      await reveal(tester, find.text('Did you know?'));
      expect(find.text('Read Wikipedia'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is AppText &&
              w.data == quiz['questions'][0]['facts'][0]['text'],
        ),
        findsOneWidget,
      );
      await reveal(tester, find.text('See my result'));
      await tester.tap(find.text('See my result'));
      await tester.pumpAndSettle();
      expect(find.text('10 / 10 points'), findsOneWidget);
      expect(state.online, isFalse);
      expect(state.progress.mastered.length, 1);
      expect(state.progress.todayAnswers, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('lesson search opens full reading and licensed offline photos', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = (await tester.runAsync(createState))!;
    await tester.pumpWidget(NepalQuizApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Learn'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'Learn layout');
    await reveal(tester, find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'Malla');
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Malla cities: more than palaces'));
    await tester.tap(find.text('Malla cities: more than palaces'));
    await tester.pumpAndSettle();
    expect(find.text('Reveal the answer'), findsNothing);
    expect(find.text('What you will learn'), findsOneWidget);
    final first = state.learning.byId('malla-cities')!;
    final picture = state.photos.firstWhere((p) => p['path'] == first['image']);
    await reveal(tester, find.textContaining('${picture['caption']} ·'));
    await tester.tap(find.textContaining('${picture['caption']} ·'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'Photo dialog layout');
    expect(find.text(picture['license']), findsOneWidget);
    expect(find.text('Copy source'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(state.online, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wrong answer gives feedback and zero points', (tester) async {
    final state = (await tester.runAsync(createState))!;
    final quiz = state.practiceQuiz(
      state.samples.where((q) => q['id'] == 'history-lumbini'),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: QuizPage(state: state, quiz: quiz),
      ),
    );
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Pokhara'));
    await tester.tap(find.text('Pokhara'));
    await tester.pump();
    await reveal(tester, find.text('Check answer'));
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    expect(find.text('A new thing to remember'), findsOneWidget);
    await reveal(tester, find.text('See my result'));
    await tester.tap(find.text('See my result'));
    await tester.pumpAndSettle();
    expect(find.text('0 / 10 points'), findsOneWidget);
    expect(state.progress.mistakes, contains('history-lumbini'));
    await reveal(tester, find.text('Practise 1 missed question'));
    expect(find.text('Practise 1 missed question'), findsOneWidget);
  });

  testWidgets('account screen gates online access before making a request', (
    tester,
  ) async {
    final state = (await tester.runAsync(createState))!;
    await tester.pumpWidget(MaterialApp(home: AccountPage(state: state)));
    await tester.pumpAndSettle();
    if (!onlineFeaturesEnabled) {
      expect(find.text('Coming soon'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Check connection'), findsNothing);
      expect(state.online, isFalse);
      expect(tester.takeException(), isNull);
      return;
    }
    final submit = find.widgetWithText(FilledButton, 'Create account');
    await reveal(tester, submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(
      find.text('Enter the server’s http:// or https:// address'),
      findsOneWidget,
    );
    expect(state.online, isFalse);
  });
}

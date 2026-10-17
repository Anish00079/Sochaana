import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nepal_quiz/custom_quizzes.dart';
import 'package:nepal_quiz/main.dart';

Map<String, dynamic> personal([String id = 'personal']) => {
  'id': id,
  'name': 'My history test',
  'questionIds': <String>[],
  'questions': [
    {
      'id': 'custom-one',
      'category': 'custom',
      'prompt': 'Which option did I choose?',
      'choices': ['One', 'Two', 'Three', 'Four'],
      'correct': 1,
      'explanation': 'Two is the answer I selected.',
      'source': 'Personal question',
      'facts': [],
    },
  ],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'saved quizzes persist, edit in place, delete, and isolate profiles',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final store = CustomQuizStore(prefs);
      await store.save(personal());
      await store.save({...personal(), 'name': 'Updated'});
      final restored = CustomQuizStore(prefs)..restore();
      expect(restored.quizzes.single['name'], 'Updated');
      expect(
        (CustomQuizStore(prefs, profile: 'another-user')..restore()).quizzes,
        isEmpty,
      );
      await restored.delete('personal');
      expect((CustomQuizStore(prefs)..restore()).quizzes, isEmpty);
    },
  );
  test('concurrent saves do not discard either quiz', () async {
    final store = CustomQuizStore(await SharedPreferences.getInstance());
    await Future.wait([
      store.save(personal('first')),
      store.save(personal('second')),
    ]);
    expect(store.quizzes.length, 2);
  });
  test('blank names, repeated choices, invalid keys and oversized quizzes fail validation', () {
    expect(
      () => CustomQuizStore.validate({...personal(), 'name': ' '}),
      throwsFormatException,
    );
    final q = (personal()['questions'] as List).single;
    for (final invalid in [
      {
        ...q,
        'choices': ['One', 'one', 'Three', 'Four'],
      },
      {...q, 'correct': 4},
    ]) {
      expect(
        () => CustomQuizStore.validate({
          ...personal(),
          'questions': [invalid],
        }),
        throwsFormatException,
      );
    }
    expect(
      () => CustomQuizStore.validate({
        ...personal(),
        'questions': [],
        'questionIds': List.generate(31, (i) => 'q$i'),
      }),
      throwsFormatException,
    );
  });
  test('resolving a saved bank selection preserves order and full length', () {
    final bank = List.generate(20, (i) => <String, dynamic>{'id': 'q$i'});
    final quiz = {
      'questionIds': bank.reversed.map((q) => q['id']).toList(),
      'questions': [],
    };
    final questions = CustomQuizStore.resolve(quiz, bank);
    expect(questions.length, 20);
    expect(questions.first['id'], 'q19');
    expect(questions.last['id'], 'q0');
  });
  testWidgets('personal grading and completion do not add practice XP', (
    tester,
  ) async {
    final state = (await tester.runAsync(() async {
      final s = QuizState();
      await s.initialize();
      return s;
    }))!;
    final quiz = state.practiceQuiz(
      (personal()['questions'] as List).cast<Map<String, dynamic>>(),
      shuffle: false,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: QuizPage(state: state, quiz: quiz),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Two'));
    await tester.tap(find.text('Two'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    expect(state.progress.mastered, isEmpty);
    expect(state.progress.answersToday(DateTime.now()), 0);
    await tester.tap(find.text('See my result'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Personal quiz complete. Your questions do not affect practice XP.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('saved personal quiz is playable in the creator at 320px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = CustomQuizStore(await SharedPreferences.getInstance());
    await store.save(personal());
    List<Map<String, dynamic>>? played;
    await tester.pumpWidget(
      MaterialApp(
        home: CustomQuizCreator(
          store: store,
          topics: const [],
          questions: const [],
          chapters: const [],
          onPlay: (q, questions) async {
            played = questions;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Play saved quiz').hitTestable(),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play saved quiz'));
    await tester.pumpAndSettle();
    expect(played?.single['correct'], 1);
    expect(tester.takeException(), isNull);
  });
}

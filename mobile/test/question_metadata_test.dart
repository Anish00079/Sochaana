import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nepal_quiz/main.dart';
import 'package:nepal_quiz/custom_quizzes.dart';
import 'package:nepal_quiz/question_metadata.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'legacy questions get nullable details; authored metadata survives storage',
    () async {
      final old = withQuestionMetadata({'id': 'old', 'facts': []});
      expect(old['yearDate'], isNull);
      expect(old['difficulty'], 1);
      expect(old['xpReward'], 10);
      final q = withQuestionMetadata({
        'id': 'custom-example',
        'category': 'custom',
        'prompt': 'Which city?',
        'choices': ['Pompeii', 'Rome', 'Athens', 'Sparta'],
        'correct': 0,
        'explanation': 'Buried by Vesuvius in AD 79.',
        'interestingFact': 'Buildings and everyday objects were preserved.',
        'yearDate': '79 AD',
        'relatedPlace': 'Pompeii',
        'hint': 'Think of a Roman city near Vesuvius.',
        'difficulty': 2,
      });
      final prefs = await SharedPreferences.getInstance();
      final store = CustomQuizStore(prefs);
      await store.save({
        'id': 'saved',
        'name': 'Example',
        'questionIds': [],
        'questions': [q],
      });
      final restored = CustomQuizStore(prefs)..restore();
      final result = CustomQuizStore.resolve(
        restored.quizzes.single,
        [],
      ).single;
      expect(result, q);
      expect(result['xpReward'], 0);
      expect(
        () => CustomQuizStore.validate({
          ...restored.quizzes.single,
          'questions': [
            {...q, 'difficulty': 9},
          ],
        }),
        throwsFormatException,
      );
    },
  );

  testWidgets(
    'hint opens on demand; date and person are revealed only after grading',
    (tester) async {
      final state = (await tester.runAsync(() async {
        final state = QuizState();
        await state.initialize();
        return state;
      }))!;
      addTearDown(state.dispose);
      expect(
        state.samples.every(
          (q) => q.containsKey('xpReward') && q.containsKey('yearDate'),
        ),
        isTrue,
      );
      final q = state.samples.firstWhere((q) => q['id'] == 'world-apollo-year');
      await tester.pumpWidget(
        MaterialApp(
          home: QuizPage(
            state: state,
            quiz: state.practiceQuiz([q], shuffle: false),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Related person:'), findsNothing);
      expect(find.textContaining('Year / date:'), findsNothing);
      expect(find.text(q['hint']), findsNothing);
      await tester.ensureVisible(find.text('Show hint'));
      await tester.tap(find.text('Show hint'));
      await tester.pumpAndSettle();
      expect(find.text(q['hint']), findsOneWidget);
      final answer = find.text(q['choices'][q['correct']]);
      await tester.ensureVisible(answer);
      await tester.tap(answer);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check answer'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Related person:'), findsOneWidget);
      expect(find.textContaining('Year / date: 1969 AD'), findsOneWidget);
      expect(find.text('Show hint'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

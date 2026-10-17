import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/main.dart';
import 'package:nepal_quiz/photos.dart';
import 'package:nepal_quiz/world_curiosity.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<QuizState> load(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final state = (await tester.runAsync(() async {
    final state = QuizState();
    await state.initialize();
    return state;
  }))!;
  addTearDown(state.dispose);
  return state;
}

void main() {
  testWidgets(
    'search finds wrapped PDF text; topic quiz contains only companion questions',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = await load(tester);
      List<Map<String, dynamic>>? selected;
      final knowledge = state.samples
          .where((q) => q['category'] == 'world-knowledge')
          .toList();
      expect(knowledge.length, 75);
      expect(
        state.samples.any((q) => q['id'].startsWith('world-reflect-')),
        isFalse,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: WorldCuriosityPage(
            topics: state.worldReflectionTopics,
            questions: knowledge,
            photos: state.photos,
            onPractice: (questions) => selected = questions,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'diaspora');
      await tester.pumpAndSettle();
      expect(find.text('1 reflection prompt in 1 topic'), findsOneWidget);
      await tester.tap(find.text('Culture & Identity'));
      await tester.pumpAndSettle();
      expect(find.byType(HeritagePhoto), findsOneWidget);
      expect(
        find.textContaining('stayed home?', findRichText: true),
        findsOneWidget,
      );
      await tester.tap(find.text('Practice 3 foundation questions'));
      expect(selected, hasLength(3));
      expect(selected!.every((q) => q['topicId'] == 'world-topic-25'), isTrue);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'zzzz-no-matches');
      await tester.pumpAndSettle();
      expect(find.textContaining('No matching questions.'), findsOneWidget);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('505 reflection prompts in 25 topics'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'new quiz hides its illustration until grading and awards mastery',
    (tester) async {
      final state = await load(tester);
      final question = state.samples.firstWhere(
        (q) => q['id'] == 'world-knowledge-cosmology',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: QuizPage(state: state, quiz: state.practiceQuiz([question])),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(HeritagePhoto), findsNothing);
      final answer = find.text(question['choices'][question['correct']]);
      await tester.scrollUntilVisible(
        answer.hitTestable(),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(answer);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check answer'));
      await tester.pumpAndSettle();
      expect(find.text(question['explanation']), findsWidgets);
      await tester.drag(find.byType(ListView), const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(find.byType(HeritagePhoto), findsOneWidget);
      expect(state.progress.mastered.contains(question['id']), isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}

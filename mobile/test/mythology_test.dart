import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/main.dart';
import 'package:nepal_quiz/mythology.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<QuizState> loadState() async {
  SharedPreferences.setMockInitialValues({'welcomeGuestV1': true});
  final state = QuizState();
  await state.initialize();
  return state;
}

void main() {
  testWidgets(
    'mythology navigation opens the dedicated section and a ten-question quiz',
    (tester) async {
      final state = (await tester.runAsync(loadState))!;
      expect(state.count('mythology'), 32);
      await tester.pumpWidget(NepalQuizApp(state: state));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Learn'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Nepal Mythology'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Nepal Mythology'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nepal Mythology'));
      await tester.pumpAndSettle();
      expect(find.text('Nepal Mythology'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Play a mythology quiz'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Play a mythology quiz'));
      await tester.pumpAndSettle();
      final quiz = tester.widget<QuizPage>(find.byType(QuizPage));
      expect((quiz.quiz['questions'] as List).length, 10);
      expect(
        (quiz.quiz['questions'] as List).every(
          (q) => q['id'].toString().startsWith('np-myth-'),
        ),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'search, empty results, source detail and story practice work on a narrow screen',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = (await tester.runAsync(loadState))!;
      String? practiced;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MythologyPage(
              guides: state.mythologyGuides,
              photos: state.photos,
              onQuiz: () {},
              onPractice: (topic) => practiced = topic,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byType(TextField),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(find.byType(TextField), 'no-matching-story');
      await tester.pumpAndSettle();
      expect(find.textContaining('No stories found.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Budhanilkantha');
      await tester.pumpAndSettle();
      expect(find.text('1 guide'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Discover Vishnu'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discover Vishnu'));
      await tester.pumpAndSettle();
      expect(find.byType(MythologyGuidePage), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Practice this story'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Read Nepal Tourism Board'), findsOneWidget);
      await tester.tap(find.text('Practice this story'));
      expect(practiced, 'vishnu');
      expect(tester.takeException(), isNull);
    },
  );
}

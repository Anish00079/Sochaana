import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/history_categories.dart';
import 'package:nepal_quiz/language.dart';
import 'package:nepal_quiz/calendar_dates.dart';
import 'package:nepal_quiz/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<Map<String, dynamic>> read(String name) =>
    (jsonDecode(File('assets/$name.json').readAsStringSync()) as List)
        .cast<Map<String, dynamic>>();

void main() {
  test('all eleven topics are playable and geographic banks are disjoint', () {
    final topics = read('history-categories');
    final nepal = read('questions'),
        world = [
          ...read('world-history'),
          ...read('history-reading-questions'),
        ];
    final chapters = read('chapters');
    expect(topics.length, 11);
    for (final topic in topics) {
      expect(
        historySelection(topic, [...nepal, ...world], chapters),
        isNotEmpty,
        reason: topic['name'],
      );
    }
    final local = historySelection(topics[3], [...nepal, ...world], chapters);
    final global = historySelection(topics[2], [...nepal, ...world], chapters);
    expect(global, world);
    expect(
      local
          .map((q) => q['id'])
          .toSet()
          .intersection(global.map((q) => q['id']).toSet()),
      isEmpty,
    );
    expect(global.every((q) => q['calendar'] == 'AD'), isTrue);
  });

  testWidgets(
    'AD scope never converts a shared Nepal answer and restores on exit',
    (tester) async {
      CalendarDates.registerQuestions([
        {
          'prompt': 'In which year?',
          'choices': ['1969 AD'],
        },
      ], {});
      await tester.pumpWidget(
        const MaterialApp(
          home: Column(
            children: [
              HistoryDateScope(adOnly: true, child: AppText('1969 AD')),
              AppText('1969 AD'),
            ],
          ),
        ),
      );
      expect(find.text('1969 AD'), findsOneWidget);
      expect(find.textContaining('BS'), findsOneWidget);
    },
  );

  testWidgets('narrow history menu opens a world-only round', (tester) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'welcomeGuestV1': true});
    final state = (await tester.runAsync(() async {
      final state = QuizState();
      await state.initialize();
      return state;
    }))!;
    await tester.pumpWidget(NepalQuizApp(state: state));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'Home at 320px');
    await tester.scrollUntilVisible(
      find.text('History').hitTestable(),
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.byType(HistoryCategoriesPage), findsOneWidget);
    expect(
      tester.takeException(),
      isNull,
      reason: 'History categories at 320px',
    );
    await tester.scrollUntilVisible(
      find.text('Play World History').hitTestable(),
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play World History'));
    await tester.pumpAndSettle();
    final quiz = tester.widget<QuizPage>(find.byType(QuizPage));
    final questions = quiz.quiz['questions'] as List;
    expect(questions.length, 10);
    expect(questions.every((q) => q['category'] == 'world-history'), isTrue);
    expect(find.textContaining('BS'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

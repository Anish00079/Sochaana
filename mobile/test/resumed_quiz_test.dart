import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/main.dart';
import 'package:nepal_quiz_api/nepal_quiz_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ResumedApi extends NepalQuizApi {
  _ResumedApi() : super('https://example.test');
  @override
  Future<dynamic> answer(String quizId, String questionId, int choice) async =>
      {
        'correct': true,
        'correctIndex': 0,
        'explanation': 'Correct.',
        'facts': <dynamic>[],
      };
  @override
  Future<dynamic> results(String id) async => {'score': 20, 'total': 2};
}

void main() {
  testWidgets('resuming a quiz shows the server total against the full round', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final state = QuizState();
    await tester.runAsync(state.initialize);
    final api = _ResumedApi();
    state.api = api;
    addTearDown(api.close);
    final questions = [
      for (var i = 0; i < 2; i++)
        {
          'id': 'resume-$i',
          'prompt': 'Question $i',
          'choices': ['Yes', 'No'],
          'category': 'science',
        },
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: QuizPage(
          state: state,
          quiz: {
            'id': 'server-round',
            'questions': questions,
            'answeredQuestionIds': ['resume-0'],
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Question 0'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Yes'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Yes'));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Check answer'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('See my result'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('See my result'));
    await tester.pumpAndSettle();
    expect(find.text('20 / 20 points'), findsOneWidget);
    expect(find.text('20 / 10 points'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

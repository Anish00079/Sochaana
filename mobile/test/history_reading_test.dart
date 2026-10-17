import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nepal_quiz/main.dart';
import 'package:nepal_quiz/language.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final id in [
    'reading-primary-source',
    'reading-mongol-unification',
    'reading-pompeii',
  ]) {
    testWidgets('$id reveals the supplied answer explanation after grading', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final state = (await tester.runAsync(() async {
        final state = QuizState();
        await state.initialize();
        return state;
      }))!;
      addTearDown(state.dispose);
      final question = state.samples.firstWhere((q) => q['id'] == id);
      expect(
        state.samples.where((q) => q['category'] == 'world-history').length,
        41,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: HistoryDateScope(
            adOnly: true,
            child: QuizPage(
              state: state,
              quiz: state.practiceQuiz([question], shuffle: false),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(question['explanation']), findsNothing);
      final answer = find.text(question['choices'][question['correct']]);
      await tester.scrollUntilVisible(
        answer.hitTestable(),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(answer);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check answer'));
      await tester.pumpAndSettle();
      expect(find.text(question['explanation']), findsOneWidget);
      expect(find.text(question['interestingFact']), findsOneWidget);
      expect(find.textContaining(' BS'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}

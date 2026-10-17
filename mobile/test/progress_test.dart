import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/main.dart';
import 'package:nepal_quiz/progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('practice XP is unique, mistakes clear after learning, and streaks cross month boundaries', () {
    final first = DateTime(2026, 1, 31, 23, 59);
    var progress = PracticeProgress().answer('q1', false, first);
    expect(progress.mastered, isEmpty);
    expect(progress.mistakes, {'q1'});
    progress = progress.answer('q1', true, first).answer('q1', true, first);
    expect(progress.mastered.length, 1);
    expect(progress.mistakes, isEmpty);
    expect(progress.streak, 1);
    expect(progress.todayAnswers, 3);
    progress = progress.answer('q2', true, DateTime(2026, 2, 1));
    expect(progress.streak, 2);
    expect(progress.todayAnswers, 1);
    expect(progress.visibleStreak(DateTime(2026, 2, 2)), 2);
    expect(progress.visibleStreak(DateTime(2026, 2, 3)), 0);
    expect(progress.answersToday(DateTime(2026, 2, 3)), 0);
    expect(progress.answer('q3', true, DateTime(2026, 2, 3)).streak, 1);
  });

  test('saved progress survives restart and chapter practice gives ten unique relevant questions', () async {
    SharedPreferences.setMockInitialValues({});
    final state = QuizState();
    await state.initialize();
    await state.recordPractice('np-history-001', true);
    await state.recordPractice('np-history-002', false);
    final restored = QuizState();
    await restored.initialize();
    expect(restored.progress.mastered, {'np-history-001'});
    expect(restored.progress.mistakes, {'np-history-002'});
    final quiz = await restored.startQuiz('history-01');
    final questions = quiz['questions'] as List;
    expect(questions.length, 10);
    expect(questions.map((q) => q['id']).toSet().length, 10);
    expect(questions.every((q) => q['category'] == 'history-01'), isTrue);
    expect(questions.any((q) => q['id'] == 'np-history-001'), isFalse);
    expect(
      (restored.reviewMistakes()['questions'] as List).single['id'],
      'np-history-002',
    );
    expect(restored.questionCount, 1483);
  });
}

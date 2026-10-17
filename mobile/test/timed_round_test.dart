import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/main.dart';
import 'package:nepal_quiz/progress.dart';
import 'package:nepal_quiz/timed_round.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<Map<String, dynamic>> questions(int count) => List.generate(
  count,
  (i) => {
    'id': 'timed-$i',
    'prompt': 'Question $i',
    'choices': ['Yes', 'No'],
    'correct': 0,
  },
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('duration choices cover 30 seconds through five minutes only', () {
    for (final seconds in timedDurations) {
      expect(
        TimedRound(questions: questions(1), seconds: seconds).remainingSeconds,
        seconds,
      );
    }
    for (final seconds in [0, 29, 31, 301, 600]) {
      expect(
        () => TimedRound(questions: questions(1), seconds: seconds),
        throwsArgumentError,
      );
    }
    expect(() => TimedRound(questions: [], seconds: 30), throwsArgumentError);
  });

  test('deadline accepts last instant but rejects answers at expiry and freezes results', () {
    var now = DateTime(2026, 9, 20);
    final round = TimedRound(
      questions: questions(5),
      seconds: 30,
      now: () => now,
      shuffle: false,
    );
    now = now.add(const Duration(milliseconds: 29999));
    expect(round.remainingSeconds, 1);
    expect(round.answer('timed-0', 0), isTrue);
    now = now.add(const Duration(milliseconds: 1));
    expect(round.answer('timed-1', 0), isFalse);
    final result = round.result!;
    expect(result.reason, TimedFinish.timeUp);
    expect(result.answered, 1);
    expect(result.elapsed, const Duration(seconds: 30));
    expect(round.finish(), same(result));
    expect(round.answer('timed-1', 0), isFalse);
    expect(() => result.answers.clear(), throwsUnsupportedError);
  });

  test('background time counts and unanswered questions are not penalized', () {
    var now = DateTime(2026, 9, 20);
    final round = TimedRound(
      questions: questions(20),
      seconds: 60,
      now: () => now,
      shuffle: false,
    );
    round.answer('timed-0', 0);
    round.answer('timed-1', 1);
    round.answer('timed-2', null);
    now = now.add(const Duration(minutes: 10));
    round.refresh();
    final result = round.result!;
    expect(
      [
        result.answered,
        result.correct,
        result.wrong,
        result.skipped,
        result.accuracy,
      ],
      [2, 1, 1, 1, 50],
    );
    expect(result.elapsed, const Duration(minutes: 1));
  });

  test('more than ten questions, no repeats, invalid choices and stale taps ignored', () {
    final pool = questions(12);
    final round = TimedRound(
      questions: [...pool, pool.first],
      seconds: 300,
      shuffle: false,
    );
    expect(round.answer('timed-0', -1), isFalse);
    expect(round.answer('timed-0', 2), isFalse);
    expect(round.answer('wrong-id', 0), isFalse);
    for (var i = 0; i < 12; i++) {
      expect(round.answer('timed-$i', 0), isTrue);
      expect(round.answer('timed-$i', 0), isFalse);
    }
    expect(round.result!.reason, TimedFinish.exhausted);
    expect(round.result!.correct, 12);
  });

  test(
    'empty early result is defined and old progress gains separate best scores',
    () {
      final round = TimedRound(questions: questions(1), seconds: 30);
      expect(round.finish().accuracy, 0);
      expect(round.result!.reason, TimedFinish.endedEarly);
      final old = PracticeProgress.fromJson({
        'mastered': ['old'],
      });
      final progress = old
          .withTimedBest('30:all', 5)
          .withTimedBest('30:all', 2)
          .withTimedBest('60:all', 8)
          .withTimedBest('30:history', 3)
          .answer('new', true, DateTime.now());
      final restored = PracticeProgress.fromJson(progress.toJson());
      expect(restored.mastered, {'old', 'new'});
      expect(restored.timedBests, {'30:all': 5, '60:all': 8, '30:history': 3});
    },
  );

  test('timed progress survives restart, excludes skips and preserves prior practice', () async {
    SharedPreferences.setMockInitialValues({});
    final state = QuizState();
    await state.initialize();
    await state.recordPractice('old', true);
    final round = TimedRound(
      questions: questions(4),
      seconds: 60,
      subject: 'history',
      shuffle: false,
    );
    round.answer('timed-0', 0);
    round.answer('timed-1', 1);
    round.answer('timed-2', null);
    await state.recordTimedRound(round.finish());
    final restored = QuizState();
    await restored.initialize();
    expect(restored.progress.mastered, {'old', 'timed-0'});
    expect(restored.progress.mistakes, {'timed-1'});
    expect(restored.progress.todayAnswers, 3);
    expect(restored.progress.timedBests, {'60:history': 1});
    expect(
      (await restored.startQuiz('history-01'))['questions'],
      hasLength(10),
    );
  });
}

import 'dart:math';

const timedDurations = [30, 60, 120, 180, 240, 300];

String timedDurationLabel(int seconds) =>
    seconds == 30 ? '30 sec' : '${seconds ~/ 60} min';

String timedBestKey(int seconds, String? subject) =>
    '$seconds:${subject ?? 'all'}';

enum TimedFinish { timeUp, exhausted, endedEarly }

class TimedAnswer {
  const TimedAnswer(this.question, this.choice, this.at);
  final Map<String, dynamic> question;
  final int? choice;
  final DateTime at;
  bool get skipped => choice == null;
  bool get correct => !skipped && choice == question['correct'];
}

class TimedResult {
  TimedResult({
    required this.seconds,
    required this.subject,
    required this.elapsed,
    required this.reason,
    required List<TimedAnswer> answers,
  }) : answers = List.unmodifiable(answers);
  final int seconds;
  final String? subject;
  final Duration elapsed;
  final TimedFinish reason;
  final List<TimedAnswer> answers;
  int get answered => answers.where((a) => !a.skipped).length;
  int get correct => answers.where((a) => a.correct).length;
  int get skipped => answers.where((a) => a.skipped).length;
  int get wrong => answered - correct;
  int get accuracy => answered == 0 ? 0 : (correct * 100 / answered).round();
  String get bestKey => timedBestKey(seconds, subject);
}

/// A personal practice round. The deadline, rather than timer ticks, decides
/// whether an answer counts, including after the app resumes from the background.
class TimedRound {
  TimedRound({
    required Iterable<Map<String, dynamic>> questions,
    required this.seconds,
    this.subject,
    DateTime Function()? now,
    bool shuffle = true,
    Random? random,
  }) : _now = now ?? DateTime.now {
    if (!timedDurations.contains(seconds)) {
      throw ArgumentError.value(
        seconds,
        'seconds',
        'Choose 30 seconds or 1–5 minutes.',
      );
    }
    _questions = {for (final q in questions) q['id'] as String: q}.values
        .toList();
    if (_questions.isEmpty) {
      throw ArgumentError('A timed round needs questions.');
    }
    if (shuffle) _questions.shuffle(random);
    startedAt = _now();
    deadline = startedAt.add(Duration(seconds: seconds));
  }

  final int seconds;
  final String? subject;
  final DateTime Function() _now;
  late final DateTime startedAt, deadline;
  late final List<Map<String, dynamic>> _questions;
  final List<TimedAnswer> _answers = [];
  TimedResult? result;

  bool get finished => result != null;
  Map<String, dynamic>? get current =>
      finished ? null : _questions[_answers.length];
  int get number => _answers.length + 1;
  int get answered => _answers.where((a) => !a.skipped).length;
  int get correct => _answers.where((a) => a.correct).length;
  int get remainingSeconds => finished
      ? 0
      : (deadline.difference(_now()).inMilliseconds / 1000).ceil().clamp(
          0,
          seconds,
        );

  void refresh() {
    if (!finished && !_now().isBefore(deadline)) finish(TimedFinish.timeUp);
  }

  bool answer(String questionId, int? choice) {
    final at = _now();
    if (finished) return false;
    if (!at.isBefore(deadline)) {
      finish(TimedFinish.timeUp);
      return false;
    }
    final question = current!;
    // Ignore stale callbacks from a question that has already advanced.
    if (question['id'] != questionId) return false;
    if (choice != null &&
        (choice < 0 || choice >= (question['choices'] as List).length)) {
      return false;
    }
    _answers.add(TimedAnswer(question, choice, at));
    if (_answers.length == _questions.length) finish(TimedFinish.exhausted);
    return true;
  }

  TimedResult finish([TimedFinish reason = TimedFinish.endedEarly]) {
    if (result != null) return result!;
    final at = _now();
    final elapsed = at
        .difference(startedAt)
        .inMilliseconds
        .clamp(0, seconds * 1000);
    result = TimedResult(
      seconds: seconds,
      subject: subject,
      elapsed: Duration(milliseconds: elapsed),
      reason: !at.isBefore(deadline) ? TimedFinish.timeUp : reason,
      answers: _answers,
    );
    return result!;
  }
}

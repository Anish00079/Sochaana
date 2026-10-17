/// Personal practice progress, stored locally and optionally synced. Competitive XP is always calculated by the server.
class PracticeProgress {
  PracticeProgress({
    Set<String>? mastered,
    Set<String>? mistakes,
    this.lastDay = '',
    this.streak = 0,
    this.todayAnswers = 0,
    Map<String, int>? timedBests,
  }) : mastered = mastered ?? {},
       mistakes = mistakes ?? {},
       timedBests = timedBests ?? {};
  final Set<String> mastered, mistakes;
  final String lastDay;
  final int streak, todayAnswers;
  final Map<String, int> timedBests;
  static String day(DateTime date) => date.toIso8601String().substring(0, 10);
  int visibleStreak(DateTime now) {
    final yesterday = day(DateTime(now.year, now.month, now.day - 1));
    return lastDay == day(now) || lastDay == yesterday ? streak : 0;
  }

  int answersToday(DateTime now) => lastDay == day(now) ? todayAnswers : 0;
  PracticeProgress answer(String id, bool correct, DateTime now) {
    final date = day(now);
    final sameDay = lastDay == date;
    return PracticeProgress(
      mastered: correct ? {...mastered, id} : (Set.of(mastered)..remove(id)),
      mistakes: correct ? (Set.of(mistakes)..remove(id)) : {...mistakes, id},
      lastDay: date,
      streak: sameDay ? streak : visibleStreak(now) + 1,
      todayAnswers: (sameDay ? todayAnswers : 0) + 1,
      timedBests: timedBests,
    );
  }

  PracticeProgress withTimedBest(String key, int correct) => PracticeProgress(
    mastered: mastered,
    mistakes: mistakes,
    lastDay: lastDay,
    streak: streak,
    todayAnswers: todayAnswers,
    timedBests: {
      ...timedBests,
      key: correct > (timedBests[key] ?? 0) ? correct : (timedBests[key] ?? 0),
    },
  );

  Map<String, dynamic> toJson() => {
    'mastered': mastered.toList(),
    'mistakes': mistakes.toList(),
    'lastDay': lastDay,
    'streak': streak,
    'todayAnswers': todayAnswers,
    'timedBests': timedBests,
  };
  factory PracticeProgress.fromJson(Map<String, dynamic> json) =>
      PracticeProgress(
        mastered: Set<String>.from(json['mastered'] ?? [])
            .difference(Set<String>.from(json['mistakes'] ?? [])),
        mistakes: Set<String>.from(json['mistakes'] ?? []),
        lastDay: json['lastDay'] as String? ?? '',
        streak: json['streak'] as int? ?? 0,
        todayAnswers: json['todayAnswers'] as int? ?? 0,
        timedBests: Map<String, int>.from(json['timedBests'] ?? {}),
      );
}

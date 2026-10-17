import 'dart:math';

/// Local, source-based drafts. No answers or facts are fetched from a server.
List<Map<String, dynamic>> draftMaterialQuestions(
  String text, {
  bool extract = true,
  bool generate = true,
}) {
  if (text.trim().isEmpty || text.length > 12000) {
    throw const FormatException(
      'Use between 1 and 12,000 characters of study material.',
    );
  }
  final result = <Map<String, dynamic>>[];
  final stamp = DateTime.now().microsecondsSinceEpoch;
  void add(
    String prompt,
    List<String> choices,
    int? correct,
    String explanation,
  ) {
    if (result.length >= 30 ||
        prompt.isEmpty ||
        prompt.length > 500 ||
        choices.length != 4 ||
        choices.any((c) => c.isEmpty || c.length > 200) ||
        choices.map((c) => c.toLowerCase()).toSet().length != 4) {
      return;
    }
    result.add({
      'id': 'custom-$stamp-${result.length}',
      'category': 'custom',
      'prompt': prompt,
      'choices': choices,
      'correct': correct ?? 0,
      'explanation': explanation,
      'source': 'Personal study material',
      'kind': 'custom',
      'facts': <dynamic>[],
      'difficulty': 1,
      'xpReward': 0,
      'answerNeedsReview': true,
      'answerMissing': correct == null,
    });
  }

  if (extract) {
    var prompt = <String>[];
    var choices = <String>[];
    int? correct;
    void flush() {
      add(
        prompt.join(' ').replaceFirst(RegExp(r'^\d+[.)]\s*'), ''),
        choices,
        correct,
        '',
      );
      prompt = [];
      choices = [];
      correct = null;
    }

    for (final raw in text.replaceAll('\r', '').split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      final option = RegExp(
        r'^([A-D])[.)]\s*(.+)$',
        caseSensitive: false,
      ).firstMatch(line);
      final answer = RegExp(
        r'^(?:answer|correct(?: answer)?)\s*:\s*([A-D])(?:[.)\s]|$)',
        caseSensitive: false,
      ).firstMatch(line);
      if (answer != null) {
        correct = answer.group(1)!.toUpperCase().codeUnitAt(0) - 65;
        flush();
      } else if (option != null) {
        final index = option.group(1)!.toUpperCase().codeUnitAt(0) - 65;
        // Ignore malformed / out-of-order options instead of shifting answers.
        if (index == choices.length) choices.add(option.group(2)!.trim());
      } else {
        if (choices.length == 4 || RegExp(r'^\d+[.)]\s').hasMatch(line)) {
          flush();
        }
        if (choices.isEmpty) {
          prompt.add(line);
        } else {
          choices[choices.length - 1] += ' $line';
        }
      }
    }
    flush();
  }

  if (generate) {
    const excluded = {
      'about',
      'after',
      'again',
      'also',
      'because',
      'before',
      'between',
      'could',
      'first',
      'from',
      'have',
      'into',
      'other',
      'their',
      'there',
      'these',
      'they',
      'this',
      'through',
      'under',
      'which',
      'while',
      'with',
      'would',
    };
    final facts = <({String sentence, String answer, int start, int end})>[];
    for (final part in text.split(RegExp(r'[.!?।\n]+'))) {
      final sentence = part.trim();
      if (sentence.length < 30 ||
          sentence.length > 420 ||
          RegExp(
            r'^(?:[A-D][.)]|answer\s*:|correct\s*:|\d+[.)])',
            caseSensitive: false,
          ).hasMatch(sentence)) {
        continue;
      }
      final words =
          RegExp(r'[A-Za-z\u0900-\u097F][A-Za-z\u0900-\u097F-]{3,}')
              .allMatches(sentence)
              .where((m) => !excluded.contains(m.group(0)!.toLowerCase()))
              .toList()
            ..sort((a, b) => b.group(0)!.length.compareTo(a.group(0)!.length));
      if (words.isEmpty || sentence.split(RegExp(r'\s+')).length < 5) continue;
      final word = words.first;
      facts.add((
        sentence: sentence,
        answer: word.group(0)!,
        start: word.start,
        end: word.end,
      ));
    }
    final random = Random();
    for (final fact in facts) {
      final alternatives =
          facts
              .map((f) => f.answer)
              .where((a) => a.toLowerCase() != fact.answer.toLowerCase())
              .fold<Map<String, String>>(
                {},
                (m, a) => m..putIfAbsent(a.toLowerCase(), () => a),
              )
              .values
              .toList()
            ..shuffle(random);
      if (alternatives.length < 3) continue;
      final choices = [fact.answer, ...alternatives.take(3)]..shuffle(random);
      add(
        'Fill in the blank: ${fact.sentence.replaceRange(fact.start, fact.end, '_____')}',
        choices,
        choices.indexOf(fact.answer),
        fact.sentence,
      );
    }
  }
  if (result.isEmpty) {
    throw const FormatException(
      'No questions found. For extraction, use a question followed by A), B), C), D) and an optional Answer: B line. To generate practice, use at least four factual sentences with different key words.',
    );
  }
  return result;
}

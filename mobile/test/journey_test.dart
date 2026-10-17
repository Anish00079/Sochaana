import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/learning_library.dart';
import 'package:nepal_quiz/progress.dart';
import 'package:nepal_quiz/language.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<LearningLibrary> load() async => LearningLibrary(
    jsonDecode(await rootBundle.loadString('assets/learning-library.json'))
        as Map<String, dynamic>,
    journeys: jsonDecode(
      await rootBundle.loadString('assets/journeys.json'),
    ) as Map<String, dynamic>,
  );
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('effective Nepali content keeps quiz choices distinct and translates lessons', () async {
    final catalog = jsonDecode(
      await rootBundle.loadString('assets/nepali-translations.json'),
    ) as Map<String, dynamic>;
    AppLanguage.contentTranslations = Map<String, String>.from(
      catalog['entries'] as Map,
    );
    final questions = jsonDecode(
      await rootBundle.loadString('assets/questions.json'),
    ) as List;
    for (final q in questions) {
      final choices = (q['choices'] as List)
          .map((s) => translateNepali(s as String))
          .toList();
      expect(choices.toSet().length, choices.length, reason: q['id']);
      expect(translateNepali(q['prompt']), isNot(q['prompt']), reason: q['id']);
    }
    final library = await load();
    for (final l in library.lessons) {
      expect(translateNepali(l['title']), isNot(l['title']));
      for (final section in l['sections']) {
        for (final paragraph in section['paragraphs']) {
          expect(translateNepali(paragraph), isNot(paragraph));
        }
      }
    }
  });
  test(
    'ordered paths cover every lesson once and place Licchavi before Malla',
    () async {
      final library = await load();
      final ids = library.routes
          .expand((r) => library.routeLessons(r['id']))
          .map((l) => l['id'])
          .toList();
      expect(ids.length, library.lessons.length);
      expect(ids.toSet().length, ids.length);
      expect(library.nextLesson('licchavi-evidence')!['id'], 'malla-cities');
      expect(library.nextLesson('compassion-protection'), isNull);
    },
  );
  test('Home suggests a start, resumes unfinished reading and advances after completion', () async {
    final library = await load();
    expect(library.suggested!['id'], 'reading-the-past');
    await library.open('licchavi-evidence');
    await library.remember('licchavi-evidence', 2);
    final restored = await load();
    await restored.restore();
    expect(restored.suggested!['id'], 'licchavi-evidence');
    expect(restored.position('licchavi-evidence'), 2);
    await restored.toggleFinished('licchavi-evidence');
    expect(restored.suggested!['id'], 'malla-cities');
    for (final lesson in restored.lessons.where(
      (l) => !restored.finished.contains(l['id']),
    )) {
      await restored.toggleFinished(lesson['id']);
    }
    expect(restored.suggested, isNull);
  });
  test('a later mistake clears mastery and old overlapping saved sets are repaired', () {
    final now = DateTime(2026, 9, 22);
    final p = PracticeProgress().answer('a', true, now).answer('a', false, now);
    expect(p.mastered, isEmpty);
    expect(p.mistakes, {'a'});
    final old = PracticeProgress.fromJson({
      'mastered': ['a', 'b'],
      'mistakes': ['a'],
    });
    expect(old.mastered, {'b'});
    expect(old.answer('a', true, now).mistakes, isEmpty);
  });
  test('all quiz chapters have a maintained reading link', () async {
    final library = await load();
    final chapters =
        jsonDecode(await rootBundle.loadString('assets/chapters.json')) as List;
    for (final chapter in chapters) {
      expect(
        library.lessonForChapter(chapter['id']),
        isNotNull,
        reason: chapter['id'],
      );
    }
  });
}

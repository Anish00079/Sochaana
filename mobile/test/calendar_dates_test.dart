import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/calendar_dates.dart';
import 'package:nepal_quiz/language.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('exact AD dates convert through the BS new-year boundary', () {
    expect(
      CalendarDates.format('20 September 2015'),
      '20 September 2015 AD / 3 Ashwin 2072 BS',
    );
    expect(
      CalendarDates.format('September 20, 2015'),
      'September 20, 2015 AD / 3 Ashwin 2072 BS',
    );
    expect(
      CalendarDates.format('13 April 2023'),
      '13 April 2023 AD / 30 Chaitra 2079 BS',
    );
    expect(
      CalendarDates.format('14 April 2023'),
      '14 April 2023 AD / 1 Baisakh 2080 BS',
    );
  });

  test(
    'year precision and older dates never invent an exact converted day',
    () {
      expect(CalendarDates.format('1951'), '1951 AD / 2007–2008 BS');
      expect(CalendarDates.format('2007 BS'), '1950–1951 AD / 2007 BS');
      expect(CalendarDates.format('1814–1816'), '1814–1816 AD / 1870–1873 BS');
      expect(CalendarDates.format('1857-58'), '1857–1858 AD / 1913–1915 BS');
      expect(CalendarDates.format('464 CE'), '464 AD / 520–521 BS');
      expect(
        CalendarDates.format('2 December 1815'),
        '2 December 1815 AD / c. 1872 BS',
      );
      expect(
        CalendarDates.format('February 1951'),
        'February 1951 AD / 2007 BS',
      );
    },
  );

  test('quantities, BCE dates and invalid dates remain unchanged', () {
    for (final text in [
      '563 BCE',
      '249 BC',
      '104 years',
      '2000 years',
      '8,848.86 m',
      '29,164,578',
      '1500 MW',
      'Rs 2000',
      '31 February 2015',
    ]) {
      expect(CalendarDates.format(text), text, reason: text);
    }
    final paired = CalendarDates.format('20 September 2015');
    expect(CalendarDates.format(paired), paired);
  });

  test('Nepali dates retain the correct source calendar and numerals', () {
    expect(
      CalendarDates.format('सन् ४६४'),
      '४६४ ईस्वी (AD) / ५२०–५२१ वि.सं. (BS)',
    );
    expect(
      CalendarDates.format('२० सेप्टेम्बर २०१५'),
      '२० सेप्टेम्बर २०१५ ईस्वी (AD) / ३ असोज २०७२ वि.सं. (BS)',
    );
    expect(
      CalendarDates.format('वि.सं. २००७'),
      '१९५०–१९५१ ईस्वी (AD) / २००७ वि.सं. (BS)',
    );
    expect(
      CalendarDates.format('उत्तरः २००७ बीएस।'),
      'उत्तरः १९५०–१९५१ ईस्वी (AD) / २००७ वि.सं. (BS)।',
    );
  });

  test('bundled questions keep distinct choices and stable grading', () {
    final questions = (jsonDecode(
      File('assets/questions.json').readAsStringSync(),
    ) as List).cast<Map<String, dynamic>>();
    final translations = Map<String, String>.from(
      jsonDecode(
            File('assets/nepali-translations.json').readAsStringSync(),
          )['entries']
          as Map,
    );
    final original = jsonEncode(questions);
    CalendarDates.registerQuestions(questions, translations);
    var formatted = 0;
    for (final q in questions) {
      final choices = (q['choices'] as List).cast<String>();
      for (final translated in [false, true]) {
        final shown = choices
            .map(
              (c) =>
                  CalendarDates.display(translated ? translations[c] ?? c : c),
            )
            .toList();
        expect(
          shown.toSet().length,
          choices.length,
          reason: '${q['id']} / $translated',
        );
        formatted += shown
            .where((c) => c.contains('AD') && c.contains('BS'))
            .length;
      }
    }
    expect(formatted, greaterThan(1000));
    expect(jsonEncode(questions), original);
    expect(CalendarDates.display('1307 questions'), '1307 questions');
    expect(
      CalendarDates.display('सही उत्तर: वि.सं. २००७'),
      contains('१९५०–१९५१'),
    );
    final sequence =
        questions.firstWhere(
              (q) => q['id'] == 'np-coverage-labour-sequence',
            )['prompt']
            as String;
    expect(
      CalendarDates.display(translations[sequence]!),
      contains('२०००–२००१'),
    );
  });

  testWidgets('both languages show paired dates on a narrow answer card', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final language = AppLanguage();
    AppLanguage.contentTranslations = {
      '20 September 2015': '२० सेप्टेम्बर २०१५',
    };
    CalendarDates.registerQuestions([
      {
        'prompt': 'On which date?',
        'choices': ['20 September 2015'],
        'explanation': '',
      },
    ], AppLanguage.contentTranslations);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: LanguageScope(
          language: language,
          child: const Scaffold(
            body: Column(
              children: [
                AppText('20 September 2015'),
                AppText('Correct answer: 20 September 2015'),
              ],
            ),
          ),
        ),
      ),
    );
    expect(
      find.text('20 September 2015 AD / 3 Ashwin 2072 BS'),
      findsOneWidget,
    );
    await language.select('ne');
    await tester.pumpAndSettle();
    expect(find.textContaining('३ असोज २०७२'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nepal_quiz/main.dart';
import 'package:nepal_quiz/design.dart';
import 'package:nepal_quiz/language.dart';
import 'package:nepal_quiz/nepal_focus.dart';
import 'package:nepal_quiz/history_journey.dart';
import 'package:nepal_quiz/learning_pages.dart';

Future<QuizState> initialize() async {
  SharedPreferences.setMockInitialValues({});
  final state = QuizState();
  await state.initialize();
  return state;
}

void main() {
  for (final code in ['en', 'ne']) {
    testWidgets('illustrated focus notes and practice at 320px in $code', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = (await tester.runAsync(initialize))!;
      final language = AppLanguage();
      await language.select(code);
      List<String>? chosen;
      await tester.pumpWidget(
        LanguageScope(
          language: language,
          child: MaterialApp(
            theme: appTheme(),
            home: NepalFocusPage(
              library: state.learning,
              photos: state.photos,
              onPractice: (ids) async {
                chosen = ids;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final notes = find
          .widgetWithText(
            ExpansionTile,
            code == 'en'
                ? 'Quick revision notes'
                : translateNepali('Quick revision notes'),
          )
          .first;
      await tester.ensureVisible(notes);
      await tester.pumpAndSettle();
      await tester.tap(notes);
      await tester.pumpAndSettle();
      expect(
        find.textContaining(code == 'en' ? '1911' : translateNepali('1911')),
        findsOneWidget,
      );
      final practice = find
          .text(
            code == 'en'
                ? 'Practice this topic'
                : translateNepali('Practice this topic'),
          )
          .first;
      await tester.ensureVisible(practice);
      await tester.pumpAndSettle();
      await tester.tap(practice);
      await tester.pumpAndSettle();
      expect(chosen, ['focus-regions', 'focus-water']);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('new timeline milestone opens its linked illustrated lesson', (
    tester,
  ) async {
    final state = (await tester.runAsync(initialize))!;
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: HistoryJourneyPage(
          library: state.learning,
          photos: state.photos,
          onPractice: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final card = find
        .ancestor(
          of: find.textContaining('1911'),
          matching: find.byType(Column),
        )
        .first;
    final button = find.descendant(
      of: card,
      matching: find.widgetWithText(TextButton, 'Read lesson'),
    );
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.byType(LearningReader), findsOneWidget);
    expect(
      tester.widget<LearningReader>(find.byType(LearningReader)).lesson['id'],
      'focus-land-water',
    );
    expect(tester.takeException(), isNull);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/language.dart';
import 'package:nepal_quiz/main.dart';
import 'package:nepal_quiz/history_atlas.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'language preference restores safely and preserves learning data',
    () async {
      SharedPreferences.setMockInitialValues({
        'practiceProgress': 'untouched',
        AppLanguage.preferenceKey: 'xx',
      });
      final language = AppLanguage();
      await language.restore();
      expect(language.code, 'en');
      await language.select('ne');
      final restored = AppLanguage();
      await restored.restore();
      expect(restored.code, 'ne');
      expect(
        (await SharedPreferences.getInstance()).getString('practiceProgress'),
        'untouched',
      );
      await restored.select('invalid');
      expect(restored.code, 'ne');
      await restored.select('en');
      expect(
        (await SharedPreferences.getInstance()).getString(
          AppLanguage.preferenceKey,
        ),
        'en',
      );
    },
  );

  test('interface translations preserve numbers and unknown source text', () {
    expect(translateNepali('QUESTION 2 OF 10'), 'प्रश्न 2 / 10');
    expect(
      translateNepali('1217 questions • 76 chapters • 60% to pass'),
      '1217 प्रश्न • 76 अध्याय • उत्तीर्ण हुन ६०%',
    );
    expect(
      translateNepali('A sourced historical question'),
      'A sourced historical question',
    );
  });

  testWidgets(
    'top switch translates navigation, preserves an active answer, and switches back',
    (tester) async {
      SharedPreferences.setMockInitialValues({'welcomeGuestV1': true});
      final state = (await tester.runAsync(() async {
        final state = QuizState();
        await state.initialize();
        return state;
      }))!;
      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(NepalQuizApp(state: state));
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('English'), findsOneWidget);
        expect(find.bySemanticsLabel('नेपाली'), findsOneWidget);
        expect(
          tester.getCenter(find.byKey(const ValueKey('language-ne'))).dy,
          tester.getCenter(find.byType(AppHeader).first).dy,
        );
        await tester.tap(find.byKey(const ValueKey('language-ne')));
        await tester.pumpAndSettle();
        expect(find.text('सिक्नुहोस्'), findsOneWidget);
        expect(find.text('प्रगति'), findsOneWidget);
        expect(find.text('नेपालबारे कति थाहा छ?'), findsOneWidget);
        expect(
          Localizations.localeOf(tester.element(find.byType(HomePage)))
              .languageCode,
          'ne',
        );

        final quiz = state.practiceQuiz(state.samples.take(2), shuffle: false);
        final question = (quiz['questions'] as List).first as Map;
        Navigator.of(tester.element(find.byType(HomePage))).push(
          MaterialPageRoute<void>(
            builder: (_) => QuizPage(state: state, quiz: quiz),
          ),
        );
        await tester.pumpAndSettle();
        final choice = find.text(
          translateNepali(question['choices'][question['correct']]),
        );
        await tester.scrollUntilVisible(choice, 200);
        await Scrollable.ensureVisible(tester.element(choice), alignment: 0.4);
        await tester.pumpAndSettle();
        await tester.tap(choice);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('language-en')));
        await tester.pumpAndSettle();
        expect(find.text('Your little adventure'), findsOneWidget);
        expect(state.language.code, 'en');
        final check = find.widgetWithText(FilledButton, 'Check answer');
        expect(tester.widget<FilledButton>(check).onPressed, isNotNull);
        await tester.ensureVisible(check);
        await tester.tap(check);
        await tester.pumpAndSettle();
        expect(state.progress.todayAnswers, 1);
        await tester.tap(find.byKey(const ValueKey('language-ne')));
        await tester.pumpAndSettle();
        expect(find.text('अर्को प्रश्न'), findsOneWidget);
        expect(state.progress.todayAnswers, 1);
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('Nepali interface fits a 320px phone with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({
      AppLanguage.preferenceKey: 'ne',
      'welcomeGuestV1': true,
    });
    final state = (await tester.runAsync(() async {
      final state = QuizState();
      await state.initialize();
      return state;
    }))!;
    await tester.pumpWidget(NepalQuizApp(state: state));
    await tester.pumpAndSettle();
    expect(find.text('NEP'), findsOneWidget);
    expect(find.text('ENG'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('सिक्नुहोस्'));
    await tester.pumpAndSettle();
    final atlas = find.text('इतिहासको एटलस');
    await Scrollable.ensureVisible(tester.element(atlas), alignment: 0.4);
    await tester.pumpAndSettle();
    expect(atlas.hitTestable(), findsOneWidget);
    await tester.tap(atlas);
    await tester.pumpAndSettle();
    expect(find.byType(HistoryAtlasPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

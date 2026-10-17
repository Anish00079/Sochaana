import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nepal_quiz/main.dart';
import 'package:nepal_quiz/facts.dart';
import 'package:nepal_quiz/history_journey.dart';
import 'package:nepal_quiz/chronicle_timeline.dart';
import 'package:nepal_quiz/language.dart';

Future<QuizState> initialized() async {
  SharedPreferences.setMockInitialValues({});
  final state = QuizState();
  await state.initialize();
  return state;
}

Future<void> reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    240,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final locale in ['en', 'ne']) {
    testWidgets(
      'dated timeline scrolls and opens lessons at 320px in $locale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final state = (await tester.runAsync(initialized))!;
        final language = AppLanguage();
        await language.select(locale);
        String? lesson;
        await tester.pumpWidget(
          LanguageScope(
            language: language,
            child: MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(1.5)),
                child: child!,
              ),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: ChronicleTimeline(
                    library: state.learning,
                    onRead: (id) => lesson = id,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final timeline = tester.widget<SingleChildScrollView>(
          find.byKey(const ValueKey('dated-timeline-scroll')),
        );
        expect(timeline.controller!.offset, 0);
        await tester.tap(
          find.byTooltip(locale == 'en' ? 'Next dates' : 'पछिल्ला मितिहरू'),
        );
        await tester.pumpAndSettle();
        expect(timeline.controller!.offset, greaterThan(0));
        timeline.controller!.jumpTo(0);
        await tester.pumpAndSettle();
        final read = find
            .widgetWithText(
              TextButton,
              locale == 'en' ? 'Read lesson' : translateNepali('Read lesson'),
            )
            .first;
        await tester.ensureVisible(read);
        await tester.pumpAndSettle();
        await tester.tap(read);
        expect(lesson, 'chronicle-origins');
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final correctThird in [true, false]) {
    testWidgets(
      'related discovery only after third graded answer (correct=$correctThird)',
      (tester) async {
        final state = (await tester.runAsync(initialized))!;
        final pool = state.samples
            .where((q) => q['category'] == 'chronicle-origins')
            .take(3)
            .toList();
        final quiz = state.practiceQuiz(pool, shuffle: false);
        await tester.pumpWidget(
          MaterialApp(
            home: QuizPage(state: state, quiz: quiz),
          ),
        );
        await tester.pumpAndSettle();
        for (var i = 0; i < 3; i++) {
          final q = quiz['questions'][i];
          expect(find.byType(AnswerDiscovery), findsNothing);
          final answer = i == 2 && !correctThird
              ? (q['correct'] + 1) % 4
              : q['correct'];
          await reveal(tester, find.text(q['choices'][answer]));
          await tester.tap(find.text(q['choices'][answer]));
          await tester.pump();
          expect(find.byType(AnswerDiscovery), findsNothing);
          await tester.tap(find.text('Check answer'));
          await tester.pumpAndSettle();
          if (i < 2) {
            expect(find.byType(AnswerDiscovery), findsNothing);
            await tester.tap(find.text('Next question'));
            await tester.pumpAndSettle();
          } else {
            expect(find.byType(AnswerDiscovery), findsOneWidget);
            await reveal(tester, find.text('A little discovery'));
            expect(find.text(q['facts'][0]['surprise']), findsOneWidget);
            await tester.tap(find.byTooltip('Dismiss discovery'));
            await tester.pumpAndSettle();
            expect(find.byType(AnswerDiscovery), findsNothing);
            await tester.tap(find.text('See my result'));
            await tester.pumpAndSettle();
            expect(find.byType(AnswerDiscovery), findsNothing);
          }
        }
        expect(state.progress.todayAnswers, 3);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'course notes and period quiz work at 320px; course order is continuous',
    (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = (await tester.runAsync(initialized))!;
      List<String>? chosen;
      await tester.pumpWidget(
        MaterialApp(
          home: HistoryJourneyPage(
            library: state.learning,
            photos: state.photos,
            onPractice: (ids) async {
              chosen = ids;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Revision notes'));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Around 1300 BCE'));
      expect(
        find.text(
          'UNESCO reported village remains near Lumbini dating to around 1300 BCE.',
        ),
        findsOneWidget,
      );
      await reveal(tester, find.text('Quiz this period').first);
      await tester.tap(find.text('Quiz this period').first);
      await tester.pumpAndSettle();
      expect(chosen, ['chronicle-origins']);
      expect(
        state.learning.nextLesson('chronicle-origins')?['id'],
        'chronicle-kingdoms',
      );
      expect(state.learning.nextLesson('chronicle-today'), isNull);
      expect(
        state.learning
            .search(query: '1300')
            .any((l) => l['id'] == 'chronicle-origins'),
        true,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

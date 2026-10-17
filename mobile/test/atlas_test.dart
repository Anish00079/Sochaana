import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/atlas_library.dart';
import 'package:nepal_quiz/history_atlas.dart';
import 'package:nepal_quiz/main.dart';
import 'package:nepal_quiz/photos.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'saved chapters persist separately from progress and toggle off',
    () async {
      SharedPreferences.setMockInitialValues({'practiceProgress': 'untouched'});
      final bookmarks = AtlasBookmarks();
      await bookmarks.restore();
      await bookmarks.toggle('atlas-west');
      final restored = AtlasBookmarks();
      await restored.restore();
      expect(restored.saved, {'atlas-west'});
      expect(
        (await SharedPreferences.getInstance()).getString('practiceProgress'),
        'untouched',
      );
      await restored.toggle('atlas-west');
      expect(restored.saved, isEmpty);
    },
  );

  test('era, topic, multiword search and progress filters intersect', () {
    final chapters = <Map<String, dynamic>>[
      {
        'id': 'a',
        'name': 'Karnali kingdoms',
        'description': 'Water pipes at Sinja',
        'era': 'Medieval',
        'eraId': 'medieval',
        'theme': 'Evidence',
        'questionCount': 8,
      },
      {
        'id': 'b',
        'name': 'Valley kingdoms',
        'description': 'Art of Patan',
        'era': 'Medieval',
        'eraId': 'medieval',
        'theme': 'Art',
        'questionCount': 8,
      },
      {
        'id': 'c',
        'name': 'Wild Nepal',
        'description': 'Nature',
        'questionCount': 8,
      },
    ];
    List<Map<String, dynamic>> filter({
      String search = '',
      String? era,
      String? theme,
      String progress = 'all',
    }) => filterAtlasChapters(
      chapters: chapters,
      mastered: {'b': 8},
      saved: {'a'},
      mistakeChapters: {'a'},
      search: search,
      era: era,
      theme: theme,
      progress: progress,
    );
    expect(filter().map((c) => c['id']), ['a', 'b']);
    expect(
      filter(
        search: ' SINJA  water ',
        era: 'medieval',
        theme: 'Evidence',
      ).map((c) => c['id']),
      ['a'],
    );
    expect(filter(era: 'ancient'), isEmpty);
    for (final mode in ['saved', 'unfinished', 'mistakes']) {
      expect(filter(progress: mode).map((c) => c['id']), ['a']);
    }
  });

  testWidgets(
    'Atlas fits a narrow screen with large text and filters practice to a chapter',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      final state = (await tester.runAsync(() async {
        final s = QuizState();
        await s.initialize();
        return s;
      }))!;
      List<Map<String, dynamic>>? practiced;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: HistoryAtlasPage(
              manifest: state.historyAtlas,
              chapters: state.chapters,
              questions: state.samples,
              photos: state.photos,
              bookmarks: state.atlasBookmarks,
              progress: state,
              mastered: () => state.progress.mastered,
              mistakes: () => state.progress.mistakes,
              onStudy: (_) async {},
              onPractice: (q) async {
                practiced = q;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byType(TextField),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(find.byType(TextField), 'Karnali: kingdoms');
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Quiz this selection'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Quiz this selection'));
      await tester.pumpAndSettle();
      expect(practiced, hasLength(8));
      expect(practiced!.every((q) => q['category'] == 'atlas-west'), isTrue);
      await tester.scrollUntilVisible(
        find.text('Study'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Atlas images appear only after a standard answer is graded', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final state = (await tester.runAsync(() async {
      final s = QuizState();
      await s.initialize();
      return s;
    }))!;
    final q = state.samples.firstWhere(
      (q) => q['id'] == 'np-atlas-west-district',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: QuizPage(state: state, quiz: state.practiceQuiz([q])),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(HeritagePhoto), findsNothing);
    await tester.ensureVisible(find.text('Dailekh'));
    await tester.drag(find.byType(ListView), const Offset(0, -180));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dailekh'));
    await tester.pump();
    await tester.ensureVisible(find.text('Check answer'));
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(find.byType(HeritagePhoto), findsOneWidget);
    expect(state.progress.mastered, contains(q['id']));
  });
}

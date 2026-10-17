import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/discovery.dart';
import 'package:nepal_quiz/discovery_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

final questions = <Map<String, dynamic>>[
  {
    'id': 'q1',
    'category': 'wild',
    'prompt': 'Where do buffalo live?',
    'facts': [
      {
        'title': 'Koshi',
        'text': 'Wild buffalo live at Koshi Tappu.',
        'url': 'https://ntb.gov.np/koshi-tappu-wildlife-reserve',
      },
    ],
  },
  {
    'id': 'q2',
    'category': 'sky',
    'prompt': 'What causes seasons?',
    'facts': [
      {
        'title': 'Seasons',
        'text': 'Earth has a tilted axis.',
        'url': 'https://spaceplace.nasa.gov/seasons/en/',
      },
    ],
  },
  {
    'id': 'q3',
    'category': 'wild',
    'prompt': 'Another buffalo question',
    'facts': [
      {
        'title': 'Koshi',
        'text': 'Wild buffalo live at Koshi Tappu.',
        'url': 'https://ntb.gov.np/koshi-tappu-wildlife-reserve',
      },
    ],
  },
];
final categories = <Map<String, dynamic>>[
  {'id': 'wild', 'parent_id': 'nature', 'name': 'Wild Nepal'},
  {'id': 'sky', 'parent_id': 'science', 'name': 'Earth and sky'},
];
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('duplicate facts collapse and search combines with subject filters', () {
    final library = DiscoveryLibrary(questions, categories);
    expect(library.entries.length, 2);
    expect(
      library.filter(query: '  KOSHI ', subject: 'nature').single.id,
      'q1',
    );
    expect(library.filter(query: 'Koshi', subject: 'science'), isEmpty);
    expect(library.filter(query: 'wild nepal').single.id, 'q1');
  });
  test(
    'rapid saves persist independently without touching practice progress',
    () async {
      SharedPreferences.setMockInitialValues({
        'practiceProgress': 'keep-existing-progress',
      });
      final library = DiscoveryLibrary(questions, categories);
      await library.restore();
      await Future.wait([library.toggle('q1'), library.toggle('q2')]);
      final restored = DiscoveryLibrary(questions, categories);
      await restored.restore();
      expect(restored.savedCount, 2);
      expect(restored.filter(savedOnly: true).map((e) => e.id), ['q1', 'q2']);
      expect(
        (await SharedPreferences.getInstance()).getString('practiceProgress'),
        'keep-existing-progress',
      );
      await restored.toggle('q1');
      final again = DiscoveryLibrary(questions, categories);
      await again.restore();
      expect(again.filter(savedOnly: true).single.id, 'q2');
    },
  );
  test(
    'daily fact stays fixed through a local day and advances at midnight',
    () {
      final library = DiscoveryLibrary(questions, categories);
      expect(
        library.daily(DateTime(2026, 9, 21, 0))!.id,
        library.daily(DateTime(2026, 9, 21, 23, 59))!.id,
      );
      expect(
        library.daily(DateTime(2026, 9, 22))!.id,
        isNot(library.daily(DateTime(2026, 9, 21))!.id),
      );
      expect(DiscoveryLibrary([], []).daily(DateTime(2026)), isNull);
    },
  );
  testWidgets('facts can be searched, saved, filtered and practised', (
    tester,
  ) async {
    final library = DiscoveryLibrary(questions, categories);
    await library.restore();
    List<Map<String, dynamic>>? practice;
    await tester.pumpWidget(
      MaterialApp(
        home: DiscoveryPage(
          library: library,
          subjects: const [('nature', 'Nature'), ('science', 'Science')],
          onPractice: (q) async => practice = q,
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Koshi');
    await tester.pumpAndSettle();
    expect(find.text('1 fact to explore'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Save fact'));
    await tester.tap(find.byTooltip('Save fact'));
    await tester.pumpAndSettle();
    expect(library.isSaved('q1'), isTrue);
    await tester.ensureVisible(find.byTooltip('Clear fact search'));
    await tester.tap(find.byTooltip('Clear fact search'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quiz these facts'));
    await tester.pumpAndSettle();
    expect(practice!.single['id'], 'q1');
    expect(tester.takeException(), isNull);
  });
}

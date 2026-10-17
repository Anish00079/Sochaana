import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nepal_quiz/learning_library.dart';
import 'package:nepal_quiz/learning_pages.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<LearningLibrary> library() async => LearningLibrary(
    jsonDecode(await rootBundle.loadString('assets/learning-library.json'))
        as Map<String, dynamic>,
  );
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('reading state persists simultaneous independent edits and never writes quiz progress', () async {
    final data = await library();
    await data.restore();
    await Future.wait([
      data.open('lumbini'),
      data.toggleSaved('lumbini'),
      data.toggleFinished('lumbini'),
      data.remember('lumbini', 2),
      data.resize(),
    ]);
    final restored = await library();
    await restored.restore();
    expect(restored.saved, contains('lumbini'));
    expect(restored.finished, contains('lumbini'));
    expect(restored.position('lumbini'), 2);
    expect(restored.resume!['id'], 'lumbini');
    expect(restored.textSize, 20);
    expect(
      (await SharedPreferences.getInstance()).getString('practiceProgress'),
      isNull,
    );
    await restored.toggleSaved('lumbini');
    await restored.toggleFinished('lumbini');
    expect(restored.search(shelf: 'Saved lessons'), isEmpty);
    expect(restored.finished, isEmpty);
  });
  test('search combines body terms, topic and saved shelf', () async {
    final data = await library();
    expect(
      data
          .search(query: '  SHERPA glaciers ', pathId: 'land')
          .map((l) => l['id']),
      contains('wild-nepal'),
    );
    expect(data.search(query: 'Sherpa', pathId: 'culture'), isEmpty);
    await data.toggleSaved('wild-nepal');
    expect(data.search(shelf: 'Saved lessons').single['id'], 'wild-nepal');
  });
  test(
    'corrupt or outdated reading preferences do not block the library',
    () async {
      SharedPreferences.setMockInitialValues({
        LearningLibrary.preferenceKey: '{broken',
      });
      final data = await library();
      await data.restore();
      expect(data.saved, isEmpty);
      SharedPreferences.setMockInitialValues({
        LearningLibrary.preferenceKey: jsonEncode({
          'saved': ['removed', 'lumbini'],
          'finished': [],
          'positions': {'lumbini': 999},
          'lastId': 'removed',
          'textSize': 100,
        }),
      });
      await data.restore();
      expect(data.saved, {'lumbini'});
      expect(data.position('lumbini'), 2);
      expect(data.resume, isNull);
      expect(data.textSize, 18);
    },
  );
  testWidgets('reading paths and cards fit a narrow screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final data = (await tester.runAsync(() async {
      final value = await library();
      await value.restore();
      return value;
    }))!;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: Scaffold(
            body: LearningHub(
              library: data,
              photos: const [],
              onPractice: (_) async {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'rain');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
    'reader works at 320px with enlarged text and offers optional related practice',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final data = (await tester.runAsync(() async {
        final value = await library();
        await value.restore();
        return value;
      }))!;
      final photos = (await tester.runAsync(
        () async => (jsonDecode(
          await rootBundle.loadString('assets/photos.json'),
        ) as List).cast<Map<String, dynamic>>(),
      ))!;
      List<String>? practiced;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
            child: LearningReader(
              library: data,
              lesson: data.byId('lumbini')!,
              photos: photos,
              onPractice: (ids) async {
                practiced = ids;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Reveal the answer'), findsNothing);
      await tester.tap(find.byTooltip('Save lesson'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(data.saved, contains('lumbini'));
      await tester.tap(find.byTooltip('Change text size'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(data.textSize, 20);
      await tester.ensureVisible(find.text('Mark as read'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark as read'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(data.finished, contains('lumbini'));
      await tester.ensureVisible(find.text('Practise this topic'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Practise this topic'));
      expect(practiced, contains('history-01'));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/brand.dart';
import 'package:nepal_quiz/history_explorer.dart';
import 'package:nepal_quiz/language.dart';
import 'package:nepal_quiz/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<QuizState> launch(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({'welcomeGuestV1': true});
  final state = (await tester.runAsync(() async {
    final state = QuizState();
    await state.initialize();
    return state;
  }))!;
  await tester.pumpWidget(NepalQuizApp(state: state));
  await tester.pumpAndSettle();
  return state;
}

int selectedTab(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

void main() {
  testWidgets('top toolbar opens scan to quiz at 320px', (tester) async {
    await launch(tester);
    tester.view.physicalSize = const Size(320, 740);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Scan to quiz'));
    await tester.pumpAndSettle();
    expect(find.text('Scan to quiz'), findsOneWidget);
    expect(find.text('Choose document or photo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'swipes and taps keep all main destinations in sync; logo returns Home',
    (tester) async {
      await launch(tester);
      final pages = find.byKey(const ValueKey('main-pages'));
      for (var i = 1; i < 5; i++) {
        await tester.drag(pages, const Offset(-320, 0));
        await tester.pumpAndSettle();
        expect(selectedTab(tester), i);
      }
      await tester.drag(pages, const Offset(320, 0));
      await tester.pumpAndSettle();
      expect(selectedTab(tester), 3);
      await tester.tap(find.byTooltip('Go to Home'));
      await tester.pumpAndSettle();
      expect(selectedTab(tester), 0);
      expect(find.text('Play now').hitTestable(), findsOneWidget);
      await tester.tap(find.text('World').hitTestable());
      await tester.pumpAndSettle();
      expect(selectedTab(tester), 1);
      expect(find.text('Play World History').hitTestable(), findsOneWidget);
      // A vertical scroll must not change the selected destination.
      await tester.drag(pages, const Offset(0, -180));
      await tester.pumpAndSettle();
      expect(selectedTab(tester), 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'World opens World-only quizzes and starts timeline and maps in World',
    (tester) async {
      await launch(tester);
      await tester.tap(find.text('World').hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Play World History'));
      await tester.pumpAndSettle();
      final quiz = tester.widget<QuizPage>(find.byType(QuizPage));
      final questions = quiz.quiz['questions'] as List;
      expect(questions, hasLength(10));
      expect(questions.every((q) => q['category'] == 'world-history'), isTrue);
      await tester.pageBack();
      await tester.pumpAndSettle();
      for (final label in ['Interactive timeline', 'Historical maps']) {
        await tester.ensureVisible(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).hitTestable());
        await tester.pumpAndSettle();
        final explorer = tester.widget<HistoryExplorerPage>(
          find.byType(HistoryExplorerPage),
        );
        expect(explorer.initialRegion, 'world');
        expect(
          explorer.initialView,
          label == 'Interactive timeline' ? 'Timeline' : label,
        );
        final worldChip = tester.widget<ChoiceChip>(
          find.byWidgetPredicate(
            (w) =>
                w is ChoiceChip &&
                w.label is AppText &&
                (w.label as AppText).data == 'World History',
          ),
        );
        expect(worldChip.selected, isTrue);
        expect(find.textContaining('BS'), findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('logo on a pushed page clears the route and selects Home', (
    tester,
  ) async {
    await launch(tester);
    await tester.tap(find.text('World').hitTestable());
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(AppBrand));
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            const Scaffold(body: Center(child: AppBrand(large: true))),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Go to Home'));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 0);
    expect(find.text('Play now').hitTestable(), findsOneWidget);
    expect(
      Navigator.of(tester.element(find.byType(AppBrand))).canPop(),
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });
}
